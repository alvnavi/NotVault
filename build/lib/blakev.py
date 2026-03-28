"""Blake-V: Multi-layer cryptographic hashing module."""

import os
import sys

sys.path.insert(0, "/home/alvnavi/venv/lib/python3.14/site-packages")

import blake3

CHUNK_SIZE = 1024
DEFAULT_BLOCK_SIZE = 65536


def compute_angle(data: bytes) -> bytes:
    """Generate deterministic angle from first 1024 bytes of data.

    Args:
        data: Input bytes (will use first 1024 bytes)

    Returns:
        32-byte deterministic angle value
    """
    first_chunk = data[:CHUNK_SIZE]
    hasher = blake3.blake3(first_chunk)
    return hasher.digest()


def compute_layer1(data: bytes) -> str:
    """Compute Layer 1 (Frontal Perspective) hash.

    Args:
        data: Full file data

    Returns:
        Hex-encoded BLAKE3 hash
    """
    hasher = blake3.blake3(data)
    return hasher.hexdigest()


def compute_layer2(angle: bytes, data: bytes) -> str:
    """Compute Layer 2 (Transversal Perspective) hash using KDF.

    Args:
        angle: 32-byte deterministic angle
        data: Full file data

    Returns:
        Hex-encoded keyed BLAKE3 hash
    """
    hasher = blake3.blake3(key=angle)
    hasher.update(data)
    return hasher.hexdigest()


def _hash_file_streaming(filepath: str, block_size: int = DEFAULT_BLOCK_SIZE):
    """Hash file using streaming for memory efficiency.

    Args:
        filepath: Path to file
        block_size: Size of chunks to read

    Returns:
        Tuple of (angle, h1, h2, file_size)
    """
    file_size = os.path.getsize(filepath)

    with open(filepath, "rb") as f:
        first_chunk = f.read(CHUNK_SIZE)

    angle = compute_angle(first_chunk)

    h1_hasher = blake3.blake3()
    h2_hasher = blake3.blake3(key=angle)

    with open(filepath, "rb") as f:
        while True:
            block = f.read(block_size)
            if not block:
                break
            h1_hasher.update(block)
            h2_hasher.update(block)

    h1 = h1_hasher.hexdigest()
    h2 = h2_hasher.hexdigest()

    return angle, h1, h2, file_size


def hash_file(filepath: str) -> dict:
    """Hash a file and return volumetric signature.

    Args:
        filepath: Path to file to hash

    Returns:
        Dictionary containing:
        - angle: hex-encoded deterministic angle
        - h1: hex-encoded Layer 1 hash
        - h2: hex-encoded Layer 2 hash
        - file_size: size in bytes
    """
    angle, h1, h2, file_size = _hash_file_streaming(filepath)

    return {"angle": angle.hex(), "h1": h1, "h2": h2, "file_size": file_size}


def hash_data(data: bytes) -> dict:
    """Hash raw data bytes and return volumetric signature.

    Args:
        data: Raw bytes to hash

    Returns:
        Dictionary containing:
        - angle: hex-encoded deterministic angle
        - h1: hex-encoded Layer 1 hash
        - h2: hex-encoded Layer 2 hash
        - file_size: size in bytes
    """
    angle = compute_angle(data)
    h1 = compute_layer1(data)
    h2 = compute_layer2(angle, data)

    return {"angle": angle.hex(), "h1": h1, "h2": h2, "file_size": len(data)}


def verify_file(filepath: str, signature: dict) -> bool:
    """Verify a file against a previously generated signature.

    Args:
        filepath: Path to file to verify
        signature: Signature dictionary to verify against

    Returns:
        True if all hashes match, False otherwise
    """
    current_signature = hash_file(filepath)

    return (
        current_signature["angle"] == signature["angle"]
        and current_signature["h1"] == signature["h1"]
        and current_signature["h2"] == signature["h2"]
        and current_signature["file_size"] == signature["file_size"]
    )
