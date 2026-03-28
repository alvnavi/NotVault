"""Blake-V CLI Interface.

Command-line interface for Blake-V protocol providing file hashing,
signature verification, and signature file management.
"""

import argparse
import hashlib
import json
import os
import sys
from datetime import datetime, timezone
from pathlib import Path
from typing import Optional

sys.path.insert(0, os.path.dirname(__file__))

from blakev import hash_file as blakev_hash_file
from pipeline import PipelineHasher, hash_file_pipeline

from . import vkey


SIGNATURE_VERSION = "1.0"
SIGNATURE_HEADER = "BLAKE-V SIGNATURE"


def parse_signature_file(filepath: str) -> dict:
    """Parse a .blakev signature file.

    Args:
        filepath: Path to .blakev file

    Returns:
        Signature dictionary
    """
    with open(filepath, "r") as f:
        content = f.read()

    if not content.startswith(SIGNATURE_HEADER):
        raise ValueError("Invalid signature file: missing header")

    signature = {"version": SIGNATURE_VERSION}

    for line in content.splitlines()[1:]:
        line = line.strip()
        if not line:
            continue
        if ":" not in line:
            continue
        key, value = line.split(":", 1)
        signature[key.strip()] = value.strip()

    signature["file_size"] = int(signature.get("file_size", 0))

    return signature


def parse_signature_json(signature_str: str) -> dict:
    """Parse inline JSON signature.

    Args:
        signature_str: JSON string

    Returns:
        Signature dictionary
    """
    return json.loads(signature_str)


def load_signature(signature_arg: str) -> dict:
    """Load signature from file path or inline JSON.

    Args:
        signature_arg: Either a file path or JSON string

    Returns:
        Signature dictionary
    """
    signature_arg = signature_arg.strip()

    if signature_arg.startswith("{"):
        return parse_signature_json(signature_arg)

    if not os.path.exists(signature_arg):
        raise FileNotFoundError(f"Signature file not found: {signature_arg}")

    return parse_signature_file(signature_arg)


def save_signature_file(
    filepath: str,
    signature: dict,
    output_path: Optional[str] = None,
) -> str:
    """Save signature to .blakev file.

    Args:
        filepath: Original file path
        signature: Signature dictionary
        output_path: Output file path (default: <file>.blakev)

    Returns:
        Path to saved signature file
    """
    if output_path is None:
        output_path = filepath + ".blakev"

    file_name = os.path.basename(filepath)
    timestamp = datetime.now(timezone.utc).isoformat()

    content = f"""{SIGNATURE_HEADER}
version: {SIGNATURE_VERSION}
angle: {signature["angle"]}
h1: {signature["h1"]}
h2: {signature["h2"]}
file_size: {signature["file_size"]}
file_name: {file_name}
timestamp: {timestamp}
"""

    with open(output_path, "w") as f:
        f.write(content)

    return output_path


def compute_traditional_hash(filepath: str, hash_type: str) -> str:
    """Compute traditional hash (SHA-512 or BLAKE3).

    Args:
        filepath: Path to file
        hash_type: Either 'sha512' or 'blake3'

    Returns:
        Hex-encoded hash
    """
    if hash_type.lower() == "sha512":
        hasher = hashlib.sha512()
        with open(filepath, "rb") as f:
            while chunk := f.read(65536):
                hasher.update(chunk)
        return hasher.hexdigest()
    elif hash_type.lower() == "blake3":
        import blake3

        hasher = blake3.blake3()
        with open(filepath, "rb") as f:
            while chunk := f.read(65536):
                hasher.update(chunk)
        return hasher.hexdigest()
    else:
        raise ValueError(f"Unsupported hash type: {hash_type}")


def format_output(
    signature: dict,
    json_output: bool = False,
    verbose: bool = False,
    timing: Optional[dict] = None,
) -> str:
    """Format signature output.

    Args:
        signature: Signature dictionary
        json_output: Output as JSON
        verbose: Include additional info
        timing: Timing dictionary

    Returns:
        Formatted output string
    """
    if json_output:
        output_data = signature.copy()
        if timing:
            output_data["timing"] = timing
        return json.dumps(output_data, indent=2)

    lines = []
    lines.append(f"angle: {signature['angle']}")
    lines.append(f"h1:    {signature['h1']}")
    lines.append(f"h2:    {signature['h2']}")
    lines.append(f"size:  {signature['file_size']} bytes")

    if verbose and timing:
        if "total_time" in timing:
            lines.append(f"time:   {timing['total_time']:.4f}s")
        if "angle_time" in timing:
            lines.append(f"angle_time:  {timing['angle_time']:.4f}s")
        if "layer1_time" in timing:
            lines.append(f"layer1_time: {timing['layer1_time']:.4f}s")
        if "layer2_time" in timing:
            lines.append(f"layer2_time: {timing['layer2_time']:.4f}s")

    return "\n".join(lines)


def cmd_hash(
    args: argparse.Namespace,
) -> int:
    """Execute hash command.

    Args:
        args: Parsed arguments

    Returns:
        Exit code
    """
    filepath = args.file

    if not os.path.exists(filepath):
        print(f"Error: File not found: {filepath}", file=sys.stderr)
        return 1

    if args.pipeline:
        result = hash_file_pipeline(filepath)
        signature = {
            "angle": result["angle"],
            "h1": result["h1"],
            "h2": result["h2"],
            "file_size": result["file_size"],
        }
        timing = result.get("timing", {})
    else:
        signature = blakev_hash_file(filepath)
        timing = {}

    if args.compare:
        try:
            other_hash = compute_traditional_hash(filepath, args.compare)
            if args.json:
                output_data = signature.copy()
                output_data[f"{args.compare}_hash"] = other_hash
                if timing:
                    output_data["timing"] = timing
                print(json.dumps(output_data, indent=2))
            else:
                print(format_output(signature, args.json, args.verbose, timing))
                print(f"{args.compare.upper()}: {other_hash}")
            return 0
        except Exception as e:
            print(f"Error computing comparison hash: {e}", file=sys.stderr)
            return 1

    if args.quiet:
        print(signature["h1"])
    else:
        print(format_output(signature, args.json, args.verbose, timing))

    return 0


def cmd_verify(
    args: argparse.Namespace,
) -> int:
    """Execute verify command.

    Args:
        args: Parsed arguments

    Returns:
        Exit code
    """
    filepath = args.file
    signature_arg = args.signature

    if not os.path.exists(filepath):
        print(f"Error: File not found: {filepath}", file=sys.stderr)
        return 1

    try:
        signature = load_signature(signature_arg)
    except Exception as e:
        print(f"Error loading signature: {e}", file=sys.stderr)
        return 1

    if args.pipeline:
        result = hash_file_pipeline(filepath)
        current_signature = {
            "angle": result["angle"],
            "h1": result["h1"],
            "h2": result["h2"],
            "file_size": result["file_size"],
        }
        timing = result.get("timing", {})
    else:
        current_signature = blakev_hash_file(filepath)
        timing = {}

    angle_match = current_signature["angle"] == signature["angle"]
    h1_match = current_signature["h1"] == signature["h1"]
    h2_match = current_signature["h2"] == signature["h2"]
    size_match = current_signature["file_size"] == signature["file_size"]

    verified = angle_match and h1_match and h2_match and size_match

    if args.json:
        print(
            json.dumps(
                {
                    "verified": verified,
                    "angle_match": angle_match,
                    "h1_match": h1_match,
                    "h2_match": h2_match,
                    "size_match": size_match,
                    "current": current_signature,
                    "expected": signature,
                }
            )
        )
    elif args.quiet:
        print("VERIFIED" if verified else "FAILED")
    else:
        if verified:
            print("Signature VERIFIED")
        else:
            print("Signature VERIFICATION FAILED")
            if not angle_match:
                print(
                    f"  angle: {current_signature['angle'][:16]}... != {signature['angle'][:16]}..."
                )
            if not h1_match:
                print(
                    f"  h1:    {current_signature['h1'][:16]}... != {signature['h1'][:16]}..."
                )
            if not h2_match:
                print(
                    f"  h2:    {current_signature['h2'][:16]}... != {signature['h2'][:16]}..."
                )
            if not size_match:
                print(
                    f"  size:  {current_signature['file_size']} != {signature['file_size']}"
                )

        if args.verbose and timing:
            print(f"\nTiming: {timing.get('total_time', 0):.4f}s")

    return 0 if verified else 1


def cmd_sign(
    args: argparse.Namespace,
) -> int:
    """Execute sign command.

    Args:
        args: Parsed arguments

    Returns:
        Exit code
    """
    filepath = args.file
    output_path = args.output

    if not os.path.exists(filepath):
        print(f"Error: File not found: {filepath}", file=sys.stderr)
        return 1

    if args.pipeline:
        result = hash_file_pipeline(filepath)
        signature = {
            "angle": result["angle"],
            "h1": result["h1"],
            "h2": result["h2"],
            "file_size": result["file_size"],
        }
        timing = result.get("timing", {})
    else:
        signature = blakev_hash_file(filepath)
        timing = {}

    try:
        saved_path = save_signature_file(filepath, signature, output_path)
    except Exception as e:
        print(f"Error saving signature: {e}", file=sys.stderr)
        return 1

    if args.quiet:
        print(saved_path)
    elif args.json:
        print(
            json.dumps({"signature": signature, "file": saved_path, "timing": timing})
        )
    else:
        print(f"Signature saved to: {saved_path}")
        if args.verbose and timing:
            print(f"Time: {timing.get('total_time', 0):.4f}s")

    return 0


def create_parser() -> argparse.ArgumentParser:
    """Create the argument parser.

    Returns:
        Configured ArgumentParser
    """
    parser = argparse.ArgumentParser(
        prog="blake-v",
        description="Blake-V: Multi-layer cryptographic hashing protocol",
    )

    parser.add_argument(
        "--pipeline",
        dest="pipeline",
        action="store_true",
        default=True,
        help="Enable pipeline processing (default: enabled)",
    )
    parser.add_argument(
        "--no-pipeline",
        dest="pipeline",
        action="store_false",
        help="Disable pipeline processing",
    )
    parser.add_argument(
        "--json",
        action="store_true",
        help="Output in JSON format",
    )
    parser.add_argument(
        "--quiet",
        action="store_true",
        help="Minimal output",
    )
    parser.add_argument(
        "-v",
        "--verbose",
        action="store_true",
        help="Verbose output with timing info",
    )
    parser.add_argument(
        "--compare",
        metavar="HASH",
        choices=["sha512", "blake3"],
        help="Compare with traditional hash (sha512, blake3)",
    )

    subparsers = parser.add_subparsers(dest="command", required=True)

    hash_parser = subparsers.add_parser(
        "hash",
        help="Compute Blake-V signature for a file",
    )
    hash_parser.add_argument("file", help="File to hash")

    verify_parser = subparsers.add_parser(
        "verify",
        help="Verify file against signature",
    )
    verify_parser.add_argument("file", help="File to verify")
    verify_parser.add_argument(
        "signature", help="Signature file (.blakev) or inline JSON"
    )

    sign_parser = subparsers.add_parser(
        "sign",
        help="Hash file and save signature to .blakev file",
    )
    sign_parser.add_argument("file", help="File to sign")
    sign_parser.add_argument(
        "-o",
        "--output",
        help="Output signature file path",
    )

    vkey_parser = subparsers.add_parser(
        "vkey",
        help="Generate keys from volumetric signatures",
    )
    vkey_parser.add_argument(
        "-f",
        "--file",
        required=True,
        help="Path to 'Innocent File' (entropy anchor)",
    )
    vkey_parser.add_argument(
        "-s",
        "--session",
        action="store_true",
        help="Activate interactive mode",
    )
    vkey_parser.add_argument(
        "-t",
        "--timeout",
        type=int,
        default=60,
        help="Timeout in seconds (default: 60)",
    )
    vkey_parser.add_argument(
        "-c",
        "--context",
        help="Context string (for non-interactive mode)",
    )
    vkey_parser.add_argument(
        "-l",
        "--length",
        type=int,
        default=32,
        help="Output key length in bytes (default: 32)",
    )
    vkey_parser.add_argument(
        "--no-wipe",
        action="store_true",
        help="Disable memory wiping (for debugging)",
    )
    vkey_parser.add_argument(
        "--new",
        action="store_true",
        help="Use enhanced interactive mode (recommended)",
    )

    return parser


def main() -> int:
    """Main entry point.

    Returns:
        Exit code
    """
    parser = create_parser()
    args = parser.parse_args()

    if args.command == "hash":
        return cmd_hash(args)
    elif args.command == "verify":
        return cmd_verify(args)
    elif args.command == "sign":
        return cmd_sign(args)
    elif args.command == "vkey":
        return vkey.main(args)
    else:
        parser.print_help()
        return 1


if __name__ == "__main__":
    sys.exit(main())
