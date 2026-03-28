"""
Blake-V Protocol Implementation
Volumetric Integrity Hashing

A multidimensional data integrity protocol that generates multiple
interdependent hash layers from deterministic angles derived from
the file content itself.

Usage:
    from blakev import hash_file, verify_file, compute_angle

    # Hash a file
    signature = hash_file("document.pdf")

    # Verify integrity
    is_valid = verify_file("document.pdf", signature)
"""

from .blakev import (
    compute_angle,
    compute_layer1,
    compute_layer2,
    hash_file,
    hash_data,
    verify_file,
)

from .pipeline import (
    PipelineHasher,
    hash_file_pipeline,
    verify_file_early,
)

__version__ = "1.0.0"
__all__ = [
    "compute_angle",
    "compute_layer1",
    "compute_layer2",
    "hash_file",
    "hash_data",
    "verify_file",
    "PipelineHasher",
    "hash_file_pipeline",
    "verify_file_early",
]
