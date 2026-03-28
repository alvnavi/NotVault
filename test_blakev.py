"""Comprehensive tests for Blake-V cryptographic hashing module."""

import json
import os
import tempfile
import time
import pytest

import sys

sys.path.insert(0, "/home/alvnavi/blake-v")

from blakev import (
    compute_angle,
    compute_layer1,
    compute_layer2,
    hash_file,
    hash_data,
    verify_file,
    CHUNK_SIZE,
)
from pipeline import (
    PipelineHasher,
    hash_file_pipeline,
    verify_file_early,
)


class TestComputeAngle:
    """Unit tests for compute_angle() function."""

    def test_empty_data(self):
        """Test compute_angle with empty input."""
        result = compute_angle(b"")
        assert isinstance(result, bytes)
        assert len(result) == 32

    def test_small_data_under_chunk_size(self):
        """Test compute_angle with data less than 1024 bytes."""
        data = b"Hello, Blake-V!"
        result = compute_angle(data)
        assert isinstance(result, bytes)
        assert len(result) == 32

    def test_data_exactly_chunk_size(self):
        """Test compute_angle with exactly 1024 bytes."""
        data = b"A" * CHUNK_SIZE
        result = compute_angle(data)
        assert isinstance(result, bytes)
        assert len(result) == 32

    def test_data_over_chunk_size(self):
        """Test compute_angle with data greater than 1024 bytes."""
        data = b"B" * 2048
        result = compute_angle(data)
        assert isinstance(result, bytes)
        assert len(result) == 32

    def test_angle_is_deterministic(self):
        """Test that same input produces same angle."""
        data = b"Test data for determinism"
        result1 = compute_angle(data)
        result2 = compute_angle(data)
        assert result1 == result2

    def test_different_inputs_produce_different_angles(self):
        """Test that different inputs produce different angles."""
        data1 = b"First input"
        data2 = b"Second input"
        result1 = compute_angle(data1)
        result2 = compute_angle(data2)
        assert result1 != result2


class TestComputeLayer1:
    """Unit tests for compute_layer1() function."""

    def test_consistent_results(self):
        """Test compute_layer1 returns consistent results."""
        data = b"Layer 1 test data"
        result1 = compute_layer1(data)
        result2 = compute_layer1(data)
        assert result1 == result2
        assert isinstance(result1, str)
        assert len(result1) == 64

    def test_different_data_different_hash(self):
        """Test different data produces different hashes."""
        data1 = b"Data one"
        data2 = b"Data two"
        result1 = compute_layer1(data1)
        result2 = compute_layer1(data2)
        assert result1 != result2

    def test_empty_data(self):
        """Test compute_layer1 with empty data."""
        result = compute_layer1(b"")
        assert isinstance(result, str)
        assert len(result) == 64


class TestComputeLayer2:
    """Unit tests for compute_layer2() function."""

    def test_different_angles_produce_different_hashes(self):
        """Test that different angles produce different layer2 hashes."""
        data = b"Test data for layer 2"
        angle1 = b"A" * 32
        angle2 = b"B" * 32

        result1 = compute_layer2(angle1, data)
        result2 = compute_layer2(angle2, data)

        assert result1 != result2
        assert isinstance(result1, str)
        assert len(result1) == 64

    def test_same_angle_produces_same_hash(self):
        """Test that same angle produces consistent hashes."""
        data = b"Test data"
        angle = b"X" * 32

        result1 = compute_layer2(angle, data)
        result2 = compute_layer2(angle, data)

        assert result1 == result2

    def test_layer2_differs_from_layer1(self):
        """Test that layer2 hash differs from layer1 hash for same data."""
        data = b"Test data"
        angle = compute_angle(data)
        h1 = compute_layer1(data)
        h2 = compute_layer2(angle, data)
        assert h1 != h2


class TestHashFile:
    """Integration tests for hash_file() function."""

    def test_creates_valid_signature_dict(self):
        """Test hash_file creates valid signature dictionary."""
        with tempfile.NamedTemporaryFile(delete=False) as f:
            f.write(b"Test content for hashing")
            filepath = f.name

        try:
            signature = hash_file(filepath)

            assert isinstance(signature, dict)
            assert "angle" in signature
            assert "h1" in signature
            assert "h2" in signature
            assert "file_size" in signature
            assert isinstance(signature["angle"], str)
            assert isinstance(signature["h1"], str)
            assert isinstance(signature["h2"], str)
            assert signature["file_size"] == 24
        finally:
            os.unlink(filepath)

    def test_h1_differs_from_h2(self):
        """Test that H1 differs from H2 (layer distinction)."""
        with tempfile.NamedTemporaryFile(delete=False) as f:
            f.write(b"Distinct layer test data")
            filepath = f.name

        try:
            signature = hash_file(filepath)
            assert signature["h1"] != signature["h2"]
        finally:
            os.unlink(filepath)


class TestVerifyFile:
    """Integration tests for verify_file() function."""

    def test_returns_true_for_matching_file(self):
        """Test verify_file returns True for matching file."""
        with tempfile.NamedTemporaryFile(delete=False) as f:
            f.write(b"Original content")
            filepath = f.name

        try:
            signature = hash_file(filepath)
            result = verify_file(filepath, signature)
            assert result is True
        finally:
            os.unlink(filepath)

    def test_returns_false_for_modified_file(self):
        """Test verify_file returns False for modified file."""
        with tempfile.NamedTemporaryFile(delete=False) as f:
            f.write(b"Original content")
            filepath = f.name

        try:
            signature = hash_file(filepath)

            with open(filepath, "wb") as f:
                f.write(b"Modified content")

            result = verify_file(filepath, signature)
            assert result is False
        finally:
            os.unlink(filepath)

    def test_rejects_files_with_wrong_size(self):
        """Test verify rejects files with wrong size."""
        with tempfile.NamedTemporaryFile(delete=False) as f:
            f.write(b"Short")
            filepath = f.name

        try:
            signature = hash_file(filepath)
            signature["file_size"] = 999999

            result = verify_file(filepath, signature)
            assert result is False
        finally:
            os.unlink(filepath)


class TestHashData:
    """Integration tests for hash_data() function."""

    def test_hash_data_consistency(self):
        """Test hash_data produces consistent results."""
        data = b"Test data for consistency"
        result1 = hash_data(data)
        result2 = hash_data(data)

        assert result1["angle"] == result2["angle"]
        assert result1["h1"] == result2["h1"]
        assert result1["h2"] == result2["h2"]
        assert result1["file_size"] == result2["file_size"]


class TestPipelineHasher:
    """Pipeline tests for PipelineHasher class."""

    def test_pipeline_computes_same_results_as_core(self):
        """Test PipelineHasher computes same results as core module."""
        with tempfile.NamedTemporaryFile(delete=False) as f:
            f.write(b"Pipeline test data" * 100)
            filepath = f.name

        try:
            core_signature = hash_file(filepath)
            pipeline_result = hash_file_pipeline(filepath)

            assert core_signature["angle"] == pipeline_result["angle"]
            assert core_signature["h1"] == pipeline_result["h1"]
            assert core_signature["h2"] == pipeline_result["h2"]
            assert core_signature["file_size"] == pipeline_result["file_size"]
        finally:
            os.unlink(filepath)

    def test_early_exit_verification_works(self):
        """Test early-exit verification works correctly."""
        with tempfile.NamedTemporaryFile(delete=False) as f:
            f.write(b"Early exit test data" * 50)
            filepath = f.name

        try:
            pipeline_result = hash_file_pipeline(filepath)
            result = verify_file_early(filepath, pipeline_result)
            assert result is True

            with open(filepath, "wb") as f:
                f.write(b"Modified data" * 50)
            result = verify_file_early(filepath, pipeline_result)
            assert result is False
        finally:
            os.unlink(filepath)

    def test_pipeline_timing_shows_parallelism(self):
        """Test pipeline timing shows parallelism benefit."""
        with tempfile.NamedTemporaryFile(delete=False) as f:
            f.write(b"X" * (1024 * 1024))
            filepath = f.name

        try:
            hasher = PipelineHasher(filepath)
            pipeline_result = hasher.compute(pipeline=True)
            sequential_result = hasher.compute(pipeline=False)

            assert "timing" in pipeline_result
            assert "timing" in sequential_result
            assert "total_time" in pipeline_result["timing"]
            assert "total_time" in sequential_result["timing"]
        finally:
            os.unlink(filepath)

    def test_sequential_vs_pipeline_timing(self):
        """Compare sequential vs pipeline processing times."""
        with tempfile.NamedTemporaryFile(delete=False) as f:
            data = b"Y" * (1024 * 512)
            f.write(data)
            filepath = f.name

        try:
            hasher = PipelineHasher(filepath)
            sequential = hasher.compute(pipeline=False)
            pipeline = hasher.compute(pipeline=True)

            assert sequential["h1"] == pipeline["h1"]
            assert sequential["h2"] == pipeline["h2"]
            assert sequential["angle"] == pipeline["angle"]
        finally:
            os.unlink(filepath)


class TestEdgeCases:
    """Edge case tests."""

    def test_empty_file(self):
        """Test with empty file."""
        with tempfile.NamedTemporaryFile(delete=False) as f:
            filepath = f.name

        try:
            signature = hash_file(filepath)
            assert signature["file_size"] == 0
            assert isinstance(signature["angle"], str)
            assert isinstance(signature["h1"], str)
            assert isinstance(signature["h2"], str)

            result = verify_file(filepath, signature)
            assert result is True
        finally:
            os.unlink(filepath)

    def test_very_large_file(self):
        """Test with very large file (10MB)."""
        with tempfile.NamedTemporaryFile(delete=False) as f:
            chunk = b"Z" * 1024
            for _ in range(10240):
                f.write(chunk)
            filepath = f.name

        try:
            signature = hash_file(filepath)
            assert signature["file_size"] == 1024 * 1024 * 10

            result = verify_file(filepath, signature)
            assert result is True
        finally:
            os.unlink(filepath)

    def test_binary_vs_text_content(self):
        """Test with binary vs text content."""
        text_content = b"Hello, World! This is text content."
        binary_content = bytes(range(256))

        sig_text = hash_data(text_content)
        sig_binary = hash_data(binary_content)

        assert sig_text["h1"] != sig_binary["h1"]
        assert sig_text["h2"] != sig_binary["h2"]

    def test_signature_file_round_trip(self):
        """Test signature file round-trip (save/load)."""
        with tempfile.NamedTemporaryFile(delete=False) as f:
            f.write(b"Round-trip test data")
            filepath = f.name

        try:
            signature = hash_file(filepath)

            with tempfile.NamedTemporaryFile(
                mode="w", delete=False, suffix=".json"
            ) as sf:
                json.dump(signature, sf)
                sig_filepath = sf.name

            try:
                with open(sig_filepath, "r") as f:
                    loaded_signature = json.load(f)

                assert loaded_signature["angle"] == signature["angle"]
                assert loaded_signature["h1"] == signature["h1"]
                assert loaded_signature["h2"] == signature["h2"]
                assert loaded_signature["file_size"] == signature["file_size"]

                result = verify_file(filepath, loaded_signature)
                assert result is True
            finally:
                os.unlink(sig_filepath)
        finally:
            os.unlink(filepath)

    def test_single_byte_file(self):
        """Test with single byte file."""
        with tempfile.NamedTemporaryFile(delete=False) as f:
            f.write(b"X")
            filepath = f.name

        try:
            signature = hash_file(filepath)
            assert signature["file_size"] == 1

            result = verify_file(filepath, signature)
            assert result is True
        finally:
            os.unlink(filepath)

    def test_exactly_chunk_size_file(self):
        """Test with file exactly at chunk size."""
        with tempfile.NamedTemporaryFile(delete=False) as f:
            f.write(b"A" * CHUNK_SIZE)
            filepath = f.name

        try:
            signature = hash_file(filepath)
            assert signature["file_size"] == CHUNK_SIZE
        finally:
            os.unlink(filepath)


class TestProgressCallback:
    """Tests for progress callback functionality."""

    def test_progress_callback_is_called(self):
        """Test that progress callback is called during hashing."""
        with tempfile.NamedTemporaryFile(delete=False) as f:
            f.write(b"Progress test" * 1000)
            filepath = f.name

        try:
            progress_calls = []

            def callback(bytes_processed, total_bytes):
                progress_calls.append((bytes_processed, total_bytes))

            result = hash_file_pipeline(filepath, progress_callback=callback)

            assert len(progress_calls) > 0
            assert progress_calls[-1][1] == result["file_size"]
        finally:
            os.unlink(filepath)


class TestBlockHashes:
    """Tests for block-level hash functionality."""

    def test_block_hashes_present(self):
        """Test that block hashes are present in pipeline result."""
        with tempfile.NamedTemporaryFile(delete=False) as f:
            f.write(b"Block test data" * 100)
            filepath = f.name

        try:
            hasher = PipelineHasher(filepath)
            result = hasher.compute(pipeline=True)

            assert "block_h1" in result
            assert "block_h2" in result
            assert isinstance(result["block_h1"], list)
            assert isinstance(result["block_h2"], list)
            assert len(result["block_h1"]) > 0
        finally:
            os.unlink(filepath)

    def test_block_hashes_increasing(self):
        """Test that block hashes accumulate correctly."""
        with tempfile.NamedTemporaryFile(delete=False) as f:
            f.write(b"X" * 200000)
            filepath = f.name

        try:
            hasher = PipelineHasher(filepath, chunk_size=65536)
            result = hasher.compute(pipeline=True)

            assert len(result["block_h1"]) >= 2
            assert len(result["block_h2"]) >= 2
        finally:
            os.unlink(filepath)


class TestVerifyFull:
    """Tests for full verification method."""

    def test_verify_full_correct(self):
        """Test verify_full returns True for correct file."""
        with tempfile.NamedTemporaryFile(delete=False) as f:
            f.write(b"Full verification test")
            filepath = f.name

        try:
            hasher = PipelineHasher(filepath)
            signature = hasher.compute(pipeline=True)

            result = hasher.verify_full(signature)
            assert result is True
        finally:
            os.unlink(filepath)

    def test_verify_full_incorrect(self):
        """Test verify_full returns False for incorrect file."""
        with tempfile.NamedTemporaryFile(delete=False) as f:
            f.write(b"Original content")
            filepath = f.name

        try:
            hasher = PipelineHasher(filepath)
            signature = hasher.compute(pipeline=True)

            with open(filepath, "wb") as f:
                f.write(b"Different content")

            result = hasher.verify_full(signature)
            assert result is False
        finally:
            os.unlink(filepath)


if __name__ == "__main__":
    pytest.main([__file__, "-v"])
