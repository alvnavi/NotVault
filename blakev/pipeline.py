"""Blake-V Pipeline Processing Module.

Concurrent threading implementation for multi-layer file hashing.
Implements the pipeline architecture described in the Blake-V white paper.
"""

import os
import sys
import threading
import time
from typing import Optional, Callable, Dict, Any, List

sys.path.insert(0, "/home/alvnavi/venv/lib/python3.14/site-packages")

import blake3

from blakev import compute_angle, CHUNK_SIZE


class PipelineHasher:
    """Concurrent pipeline hasher for Blake-V multi-layer hashing.

    Implements the pipeline architecture:
    - Layer 1 (Frontal): H1 = BLAKE3(M) - processes full file for primary baseline
    - Layer 2 (Transversal): H2 = BLAKE3-KDF(Ad, M) - concurrent thread using angle as key

    The pipeline processes blocks concurrently: while Layer 1 processes block n,
    Layer 2 processes block n-1 under the new angle.
    """

    def __init__(self, filepath: str, chunk_size: int = 65536):
        """Initialize the pipeline hasher.

        Args:
            filepath: Path to the file to hash
            chunk_size: Size of chunks to read (default 64KB)
        """
        self.filepath = filepath
        self.chunk_size = chunk_size
        self.file_size = os.path.getsize(filepath)

        self._angle: Optional[bytes] = None
        self._h1: Optional[str] = None
        self._h2: Optional[str] = None
        self._block_h1: List[str] = []
        self._block_h2: List[str] = []

        self._stop_event = threading.Event()
        self._angle_ready = threading.Event()
        self._h1_ready = threading.Event()
        self._h2_ready = threading.Event()

        self._progress_callback: Optional[Callable[[int, int], None]] = None

        self._timing: Dict[str, float] = {}

    def set_progress_callback(self, callback: Callable[[int, int], None]) -> None:
        """Set progress callback for large files.

        Args:
            callback: Function that receives (bytes_processed, total_bytes)
        """
        self._progress_callback = callback

    def _read_file_blocks(self):
        """Read file blocks and yield them.

        Yields:
            Tuple of (block_number, block_data)
        """
        block_num = 0
        with open(self.filepath, "rb") as f:
            while True:
                if self._stop_event.is_set():
                    break
                block = f.read(self.chunk_size)
                if not block:
                    break
                yield block_num, block
                block_num += 1
                if self._progress_callback:
                    self._progress_callback(
                        min(block_num * self.chunk_size, self.file_size), self.file_size
                    )

    def _layer1_worker(self):
        """Layer 1 worker thread - computes H1 = BLAKE3(M)."""
        start_time = time.perf_counter()

        hasher = blake3.blake3()

        for block_num, block in self._read_file_blocks():
            if self._stop_event.is_set():
                break
            hasher.update(block)
            self._block_h1.append(hasher.copy().hexdigest())

        if not self._stop_event.is_set():
            self._h1 = hasher.hexdigest()

        self._timing["layer1_time"] = time.perf_counter() - start_time
        self._h1_ready.set()

    def _layer2_worker(self):
        """Layer 2 worker thread - computes H2 = BLAKE3-KDF(Ad, M)."""
        self._angle_ready.wait()

        if self._angle is None:
            return

        start_time = time.perf_counter()

        hasher = blake3.blake3(key=self._angle)

        first_block = True
        for block_num, block in self._read_file_blocks():
            if self._stop_event.is_set():
                break

            if first_block:
                first_block = False

            hasher.update(block)
            self._block_h2.append(hasher.copy().hexdigest())

        if not self._stop_event.is_set():
            self._h2 = hasher.hexdigest()

        self._timing["layer2_time"] = time.perf_counter() - start_time
        self._h2_ready.set()

    def _compute_angle(self) -> bytes:
        """Compute the deterministic angle from the first 1024 bytes.

        Returns:
            32-byte angle value
        """
        start_time = time.perf_counter()

        with open(self.filepath, "rb") as f:
            first_chunk = f.read(CHUNK_SIZE)

        self._angle = compute_angle(first_chunk)

        self._timing["angle_time"] = time.perf_counter() - start_time
        self._angle_ready.set()

        return self._angle

    def compute(self, pipeline: bool = True) -> Dict[str, Any]:
        """Compute the Blake-V volumetric signature.

        Args:
            pipeline: If True, use concurrent pipeline processing.
                      If False, process layers sequentially.

        Returns:
            Dictionary containing:
            - angle: hex-encoded deterministic angle
            - h1: hex-encoded Layer 1 hash
            - h2: hex-encoded Layer 2 hash
            - file_size: size in bytes
            - timing: dictionary of timing information
            - block_h1: list of block-level H1 hashes (for early-exit)
            - block_h2: list of block-level H2 hashes (for early-exit)
        """
        self._stop_event.clear()
        self._angle_ready.clear()
        self._h1_ready.clear()
        self._h2_ready.clear()

        self._block_h1 = []
        self._block_h2 = []
        self._timing = {}

        total_start = time.perf_counter()

        self._compute_angle()

        if pipeline:
            thread_h1 = threading.Thread(target=self._layer1_worker, daemon=True)
            thread_h2 = threading.Thread(target=self._layer2_worker, daemon=True)

            thread_h1.start()
            thread_h2.start()

            thread_h1.join()
            thread_h2.join()
        else:
            self._layer1_worker()
            self._layer2_worker()

        self._timing["total_time"] = time.perf_counter() - total_start

        return {
            "angle": self._angle.hex() if self._angle else None,
            "h1": self._h1,
            "h2": self._h2,
            "file_size": self.file_size,
            "timing": self._timing,
            "block_h1": self._block_h1,
            "block_h2": self._block_h2,
            "chunk_size": self.chunk_size,
        }

    def compute_sequential(self) -> Dict[str, Any]:
        """Compute signature without pipeline (sequential processing).

        Returns:
            Dictionary containing signature and timing info
        """
        return self.compute(pipeline=False)

    def verify_early(self, signature: Dict[str, Any]) -> bool:
        """Early-exit verification against a previously generated signature.

        Checks block-by-block and stops immediately if any hash doesn't match.

        Args:
            signature: Signature dictionary from compute()

        Returns:
            True if all hashes match, False otherwise (or mismatch found)
        """
        self._stop_event.clear()
        self._angle_ready.clear()

        with open(self.filepath, "rb") as f:
            first_chunk = f.read(CHUNK_SIZE)

        current_angle = compute_angle(first_chunk)

        if current_angle.hex() != signature.get("angle"):
            return False

        hasher_h1 = blake3.blake3()
        hasher_h2 = blake3.blake3(key=current_angle)

        expected_blocks = signature.get("block_h1", [])
        block_idx = 0

        with open(self.filepath, "rb") as f:
            while True:
                block = f.read(self.chunk_size)
                if not block:
                    break

                hasher_h1.update(block)
                hasher_h2.update(block)

                current_h1_block = hasher_h1.copy().hexdigest()
                current_h2_block = hasher_h2.copy().hexdigest()

                if block_idx < len(expected_blocks):
                    expected_h1_block = expected_blocks[block_idx]
                    if current_h1_block != expected_h1_block:
                        return False

                if block_idx < len(signature.get("block_h2", [])):
                    expected_h2_block = signature["block_h2"][block_idx]
                    if current_h2_block != expected_h2_block:
                        return False

                block_idx += 1

        return True

    def verify_full(self, signature: Dict[str, Any]) -> bool:
        """Full verification against a signature.

        Args:
            signature: Signature dictionary from compute()

        Returns:
            True if all hashes match, False otherwise
        """
        result = self.compute(pipeline=True)

        return (
            result["angle"] == signature.get("angle")
            and result["h1"] == signature.get("h1")
            and result["h2"] == signature.get("h2")
            and result["file_size"] == signature.get("file_size")
        )


def hash_file_pipeline(
    filepath: str,
    chunk_size: int = 65536,
    progress_callback: Optional[Callable[[int, int], None]] = None,
) -> Dict[str, Any]:
    """Convenience function to hash a file using the pipeline.

    Args:
        filepath: Path to file to hash
        chunk_size: Size of chunks to read
        progress_callback: Optional progress callback

    Returns:
        Signature dictionary with timing info
    """
    hasher = PipelineHasher(filepath, chunk_size)
    if progress_callback:
        hasher.set_progress_callback(progress_callback)
    return hasher.compute(pipeline=True)


def verify_file_early(filepath: str, signature: Dict[str, Any]) -> bool:
    """Convenience function for early-exit verification.

    Args:
        filepath: Path to file to verify
        signature: Signature to verify against

    Returns:
        True if verification passes, False otherwise
    """
    hasher = PipelineHasher(filepath)
    return hasher.verify_early(signature)
