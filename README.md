# Blake-V Protocol

**Volumetric Integrity Hashing**

A multidimensional data integrity protocol that generates multiple interdependent hash layers from deterministic angles derived from the file content itself.

## Features

- **Multidimensional Hashing**: Generates H1 (frontal) and H2 (transversal) hashes
- **Deterministic Angles**: File content-derived rotation vector
- **Pipeline Processing**: Concurrent threading for parallel computation
- **Early-Exit Verification**: Stop on first hash mismatch
- **CLI Interface**: Simple command-line usage

## Installation

```bash
pip install blake-v
```

Or install in development mode:

```bash
pip install -e .
```

## Usage

### Command Line

```bash
# Hash a file
blake-v hash document.pdf

# Sign and save signature
blake-v sign document.pdf -o document.pdf.blakev

# Verify against signature
blake-v verify document.pdf document.pdf.blakev

# Verbose with timing
blake-v -v hash document.pdf

# JSON output
blake-v --json hash document.pdf

# Compare with traditional hash
blake-v --compare sha512 hash document.pdf
```

### Python API

```python
from blakev import hash_file, verify_file

# Hash a file
signature = hash_file("document.pdf")
print(signature)
# {'angle': '...', 'h1': '...', 'h2': '...', 'file_size': 1234}

# Verify integrity
is_valid = verify_file("document.pdf", signature)
print(f"Valid: {is_valid}")
```

## Architecture

1. **Angle Genesis**: First 1024 bytes generate deterministic angle (Ad)
2. **Layer 1 (Frontal)**: H1 = BLAKE3(M)
3. **Layer 2 (Transversal)**: H2 = BLAKE3-KDF(Ad, M)

## License

MIT
