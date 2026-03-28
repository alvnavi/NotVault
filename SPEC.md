# Blake-V Protocol Specification

## Version 1.0

## 1. Overview

The Blake-V Protocol is a multi-layer cryptographic hashing framework that provides volumetric file verification through layered hashing with deterministic angle generation. It combines BLAKE3's high-performance hashing with key derivation capabilities to create interdependent hash signatures that offer enhanced security and flexible verification options.

## 2. Terminology

- **M**: Input message/file data
- **Ad**: Deterministic Angle - a 256-bit value derived from the first 1024 bytes of the file
- **H1**: Layer 1 hash (Frontal Perspective) - baseline hash of the full file
- **H2**: Layer 2 hash (Transversal Perspective) - key-derived hash using Ad as key
- **KDF**: Key Derivation Function (BLAKE3's built-in derive_key)
- **Chunk**: 1024-byte segment used for angle generation
- **Block**: Processing unit for stream-based file handling (configurable, default 64KB)

## 3. Architecture

### 3.1 Layer Structure

```
┌─────────────────────────────────────────────────────────┐
│                    Blake-V Protocol                      │
├─────────────────────────────────────────────────────────┤
│  Layer 0: Angle Genesis (Chunk 0 processing)            │
│  - Input: First 1024 bytes of M                         │
│  - Output: Ad (Deterministic Angle)                      │
├─────────────────────────────────────────────────────────┤
│  Layer 1: Frontal Perspective (Primary Baseline)         │
│  - Input: Full file M                                    │
│  - Output: H1 = BLAKE3(M)                                │
│  - Thread: Main processing thread                        │
├─────────────────────────────────────────────────────────┤
│  Layer 2: Transversal Perspective (Angle-Derived)        │
│  - Input: Full file M + Ad (as key)                      │
│  - Output: H2 = BLAKE3-KDF(Ad, M)                        │
│  - Thread: Concurrent thread (starts after Ad ready)    │
└─────────────────────────────────────────────────────────┘
```

### 3.2 Processing Pipeline

```
File Input
    │
    ▼
┌────────────┐
│ Read First │──▶ Angle Genesis (Chunk 0) ──▶ Ad
│  1024 bytes│
└────────────┘
    │
    │ (Ad available)
    ▼              ┌─────────────────┐
┌────────────┐     │ Layer 2 Thread  │
│ Read Block │────▶│ H2 = KDF(Ad, M) │
│    n       │     └─────────────────┘
└────────────┘
    │
    ▼
┌────────────┐     ┌─────────────────┐
│ Read Block │────▶│ Layer 1 Thread  │
│   n+1      │     │ H1 = BLAKE3(M)  │
└────────────┘     └─────────────────┘
    │
    ▼
┌────────────────────────────────────┐
│     Volumetric Signature Output    │
│   {Ad, H1, H2, [H3...Hn]}          │
└────────────────────────────────────┘
```

## 4. Functionality Specification

### 4.1 Angle Genesis (Layer 0)

**Purpose**: Generate a deterministic angle value from the file's initial content.

**Input**: First 1024 bytes of the file (or entire file if smaller)

**Process**:
1. Read the first 1024 bytes of the input file
2. If file size < 1024 bytes, read entire file
3. Compute `Ad = BLAKE3(first_chunk)` 
4. Ad is a 256-bit (32-byte) value

**Properties**:
- Deterministic: Same file always produces same Ad
- Intrinsic: Derived from file content, not external input
- Public: Ad is included in output signature

### 4.2 Layer 1 - Frontal Perspective

**Purpose**: Establish the primary baseline hash of the file.

**Input**: Complete file data M

**Process**:
1. Initialize BLAKE3 hasher
2. Process file in streaming fashion (64KB blocks by default)
3. Finalize hash to produce H1
4. Output: 256-bit hex-encoded string

**Properties**:
- Standard BLAKE3 hash of entire file
- Provides baseline verification capability

### 4.3 Layer 2 - Transversal Perspective

**Purpose**: Generate angle-derived hash for volumetric verification.

**Input**: 
- Full file data M
- Ad (Deterministic Angle as key)

**Process**:
1. Use BLAKE3's key derivation function
2. Derive key from Ad using context "blake-v-layer2"
3. Hash complete file using derived key
4. Output: 256-bit hex-encoded string

**Properties**:
- Cryptographically bound to Ad
- Different from H1 unless Ad is zero-equivalent
- Enables angle-based verification

### 4.4 Volumetric Signature

**Output Format** (JSON):
```json
{
  "version": "1.0",
  "angle": "<hex-encoded Ad>",
  "layers": {
    "H1": "<hex-encoded primary hash>",
    "H2": "<hex-encoded angle-derived hash>"
  },
  "metadata": {
    "file_size": <integer>,
    "angle_genesis_bytes": <integer>,
    "block_size": <integer>
  }
}
```

**Text Format** (Alternative):
```
BLAKE-V1
Ad:<hex>
H1:<hex>
H2:<hex>
Size:<bytes>
```

### 4.5 Verification Modes

**Full Verification**: Validate all hashes match
**Early-Exit Verification**: 
- Check H1 first; exit immediately on mismatch
- Optionally check H2 only if H1 matches

**Angle-Only Verification**: 
- Verify Ad matches (useful for quick file identification)

## 5. Technical Specification

### 5.1 Dependencies

- Python 3.8+
- blake3 (via `pip install blake3`)
- Standard library: threading, json, argparse, pathlib

### 5.2 Package Structure

```
blake-v/
├── blake_v/
│   ├── __init__.py
│   ├── core.py          # Core hashing algorithms
│   ├── pipeline.py      # Concurrent processing
│   ├── cli.py           # Command-line interface
│   └── exceptions.py    # Custom exceptions
├── tests/
│   ├── test_core.py
│   ├── test_pipeline.py
│   └── test_integration.py
├── pyproject.toml
├── README.md
└── SPEC.md
```

### 5.3 Class Design

**BlakeVHasher** (core.py):
```python
class BlakeVHasher:
    def __init__(self, block_size: int = 65536): ...
    def compute_angle(self, file_path: str) -> bytes: ...
    def compute_h1(self, file_path: str) -> str: ...
    def compute_h2(self, file_path: str, angle: bytes) -> str: ...
    def compute_signature(self, file_path: str) -> dict: ...
```

**PipelineProcessor** (pipeline.py):
```python
class PipelineProcessor:
    def __init__(self, block_size: int = 65536): ...
    def process_file(self, file_path: str) -> dict: ...
    def verify_file(self, file_path: str, signature: dict) -> bool: ...
```

### 5.4 Threading Model

```
Main Thread:
├── Read first 1024 bytes ──▶ Compute Ad
│                                  │
│                                  ▼ (signal event)
├── Layer 2 Thread: ◀────── Wait for Ad
│   ├── Read file blocks
│   ├── Compute H2 = KDF(Ad, M)
│   └── Store result
│
└── Layer 1 Thread:
    ├── Read file blocks
    ├── Compute H1 = BLAKE3(M)
    └── Store result
```

### 5.5 Streaming Processing

- Default block size: 64KB (65536 bytes)
- Configurable block size: 4KB to 16MB
- Memory-efficient for large files
- Progress callback support for CLI

## 6. CLI Interface

### 6.1 Commands

**Hash a file**:
```bash
blake-v hash <file> [-o OUTPUT] [--format json|text]
```

**Verify a file**:
```bash
blake-v verify <file> <signature> [--early-exit]
```

**Generate signature file**:
```bash
blake-v sign <file> -o signature.json
```

### 6.2 Options

| Option | Description | Default |
|--------|-------------|---------|
| `-o, --output` | Output file path | stdout |
| `-f, --format` | Output format | json |
| `-b, --block-size` | Streaming block size | 65536 |
| `--early-exit` | Enable early-exit verification | false |

## 7. Security Considerations

1. **Collision Resistance**: Inherits BLAKE3's collision resistance
2. **Key Separation**: Layer 2 uses distinct derivation context
3. **Deterministic Output**: No salt/nonce; signature is reproducible
4. **Side-Channel**: Constant-time operations where applicable

## 8. Performance Characteristics

- **Angle Computation**: O(1) - fixed 1024 bytes
- **Layer 1**: O(n) where n = file size
- **Layer 2**: O(n) with parallel execution
- **Memory**: O(block_size) - streaming architecture

## 9. Error Handling

| Error | Cause | Handling |
|-------|-------|----------|
| FileNotFoundError | Input file missing | Raise with path |
| PermissionError | Read access denied | Raise with path |
| InvalidSignatureError | Malformed signature | Raise with details |
| VerificationFailedError | Hash mismatch | Return False (verify) |

## 10. Testing Requirements

- Unit tests for each layer computation
- Integration tests for pipeline processing
- Verification tests with known inputs
- Large file handling tests (>1GB)
- Concurrency tests

## 11. Reference Implementation Notes

- Use `blake3.blake3()` for standard hashing
- Use `blake3.Blake3(key=...).update()` for key-derived hashing
- Use `threading.Event` for layer synchronization
- Use `queue.Queue` for result collection if needed

## 12. Appendix: BLAKE3 KDF Usage

```python
import blake3

# Layer 1: Standard hash
hasher = blake3.blake3()
hasher.update(file_data)
h1 = hasher.hexdigest()

# Layer 2: Key-derived hash
key_hasher = blake3.blake3(key=angle_bytes)
key_hasher.update(file_data)
h2 = key_hasher.hexdigest()
```

## 13. Revision History

| Version | Date | Changes |
|---------|------|---------|
| 1.0 | 2026-03-17 | Initial specification |
