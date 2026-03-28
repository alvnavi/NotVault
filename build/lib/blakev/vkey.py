import argparse
import sys
import ctypes
import ctypes.util
import getpass
import signal
import os
import threading
import json
import shutil
from pathlib import Path
from typing import Optional

try:
    from blake3 import blake3
except ImportError:
    import hashlib

    def blake3(data):
        class Blake3Mock:
            def digest(self, n):
                return hashlib.blake2b(data, digest_size=n).digest()

        return Blake3Mock()


try:
    from cryptography.hazmat.primitives.ciphers.aead import AESGCM
except ImportError:
    AESGCM = None


ANSI_RESET = "\033[0m"
ANSI_BOLD = "\033[1m"
ANSI_RED = "\033[91m"
ANSI_GREEN = "\033[92m"
ANSI_YELLOW = "\033[93m"
ANSI_BLUE = "\033[94m"
ANSI_MAGENTA = "\033[95m"
ANSI_CYAN = "\033[96m"
ANSI_WHITE = "\033[97m"


def clear_screen() -> None:
    os.system("cls" if os.name == "nt" else "clear")


def print_banner() -> None:
    banner = rf"""
{ANSI_MAGENTA}{ANSI_BOLD}
   __ _                 
  / /| |____   __ _ _ __ 
 / / | '_ \ \ / _` | '__|
/ /__| | | \ | (_| | |   
\____/_| |_/\_\__,_|_|   
                        {ANSI_RESET}
{ANSI_CYAN}vkey - Volumetric Key Derivation{ANSI_RESET}

{ANSI_YELLOW}╔════════════════════════════════════════════════╗
║  Secure Key Derivation from Entropy Anchors  ║
╚════════════════════════════════════════════════╝{ANSI_RESET}
"""
    print(banner)


def print_prompt(text: str) -> None:
    print(f"{ANSI_CYAN}{ANSI_BOLD}vkey>{ANSI_RESET} {text}")


def print_success(text: str) -> None:
    print(f"{ANSI_GREEN}✓ {text}{ANSI_RESET}")


def print_error(text: str) -> None:
    print(f"{ANSI_RED}✗ {text}{ANSI_RESET}")


def print_info(text: str) -> None:
    print(f"{ANSI_CYAN}ℹ {text}{ANSI_RESET}")


def print_key(key: bytes, context: str, password: Optional[str] = None) -> None:
    key_hex = key.hex()
    formatted_key = " ".join([key_hex[i : i + 8] for i in range(0, len(key_hex), 8)])
    password_line = ""
    if password is not None:
        password_line = f"""
{ANSI_YELLOW}Password:{ANSI_RESET} {ANSI_WHITE}{password}{ANSI_RESET}
"""
    print(f"""
{ANSI_GREEN}{ANSI_BOLD}╔════════════════════════════════════════════════╗
║  DERIVED KEY                                  ║
╚════════════════════════════════════════════════╝{ANSI_RESET}
{ANSI_YELLOW}Context:{ANSI_RESET} {context}
{ANSI_GREEN}Key:{ANSI_RESET}   {ANSI_WHITE}{formatted_key}{ANSI_RESET}
{ANSI_YELLOW}Length:{ANSI_RESET} {len(key)} bytes ({len(key) * 8} bits)
{password_line}{ANSI_RESET}""")


class Preferences:
    def __init__(self):
        self.config_dir = Path.home() / ".config" / "vkey"
        self.config_file = self.config_dir / "preferences.json"
        self._data: dict = {
            "length": 32,
            "layers": 1,
            "tar": False,
            "timeout_enabled": False,
            "timeout_value": 300,
            "clipboard_auto": True,
            "crypt_mode": "aes-gcm",
            "standard": True,
        }
        self.load()

    def save(self) -> None:
        self.config_dir.mkdir(parents=True, exist_ok=True)
        with open(self.config_file, "w") as f:
            json.dump(self._data, f, indent=2)

    def load(self) -> None:
        if self.config_file.exists():
            try:
                with open(self.config_file, "r") as f:
                    loaded = json.load(f)
                    self._data.update(loaded)
            except (json.JSONDecodeError, IOError):
                pass

    def get(self, key: str, default=None):
        return self._data.get(key, default)

    def set(self, key: str, value) -> None:
        self._data[key] = value
        self.save()

    def reset(self) -> None:
        self._data = {
            "length": 32,
            "layers": 1,
            "tar": False,
            "timeout_enabled": False,
            "timeout_value": 300,
            "clipboard_auto": True,
            "crypt_mode": "aes-gcm",
            "standard": True,
        }
        self.save()

    def show(self) -> str:
        lines = [
            f"{ANSI_YELLOW}╔════════════════════════════════════════════════╗",
            "║  PREFERENCES                                  ║",
            "╚════════════════════════════════════════════════╝" + ANSI_RESET,
        ]
        for key, value in self._data.items():
            lines.append(f"  {ANSI_CYAN}{key}:{ANSI_RESET} {value}")
        return "\n".join(lines)


preferences = Preferences()


def load_innocent_file(filepath: str) -> bytes:
    with open(filepath, "rb") as f:
        content = f.read()
    return blake3(content).digest(32)


def derive_key(ikm: bytes, context: str, length: int = 32) -> bytes:
    ikm_key = blake3(ikm).digest(32)
    hasher = blake3(key=ikm_key)
    hasher.update(context.encode("utf-8"))

    if length <= 32:
        return hasher.digest(length)

    blocks = []
    for i in range((length + 31) // 32):
        block_hasher = blake3(key=ikm_key)
        block_hasher.update(context.encode("utf-8"))
        block_hasher.update(bytes([i]))
        blocks.append(block_hasher.digest(32))

    return b"".join(blocks)[:length]


try:
    libc = ctypes.CDLL(ctypes.util.find_library("c"), use_errno=True)
    mlock = libc.mlock
    mlock.argtypes = [ctypes.c_void_p, ctypes.c_size_t]
    mlock.restype = ctypes.c_int
    munlock = libc.munlock
    munlock.argtypes = [ctypes.c_void_p, ctypes.c_size_t]
    munlock.restype = ctypes.c_int

    def mlock_memory(addr: int, length: int) -> None:
        try:
            mlock(addr, length)
        except PermissionError:
            pass

    def munlock_memory(addr: int, length: int) -> None:
        try:
            munlock(addr, length)
        except PermissionError:
            pass

    MEMORY_LOCKING_AVAILABLE = True
except Exception:
    MEMORY_LOCKING_AVAILABLE = False

    def mlock_memory(addr: int, length: int) -> None:
        pass

    def munlock_memory(addr: int, length: int) -> None:
        pass


class SecureBuffer:
    def __init__(self, data: bytes):
        self._buffer = bytearray(data)
        self._length = len(data)
        if MEMORY_LOCKING_AVAILABLE:
            try:
                mlock_memory(
                    ctypes.addressof(ctypes.create_string_buffer(bytes(self._buffer))),
                    self._length,
                )
            except Exception:
                pass

    def __bytes__(self) -> bytes:
        return bytes(self._buffer)

    def __len__(self) -> int:
        return self._length

    def wipe(self) -> None:
        if hasattr(self, "_buffer"):
            for i in range(len(self._buffer)):
                self._buffer[i] = 0

    def __del__(self):
        self.wipe()

    @property
    def raw(self) -> bytearray:
        return self._buffer

    def hex(self) -> str:
        return self._buffer.hex()


class VKeySession:
    def __init__(self, file_path: str, master_secret: SecureBuffer):
        self.file_path = file_path
        self._master_secret = master_secret
        self._file_hash = load_innocent_file(file_path)
        self._session_ikm = bytearray(self._file_hash + bytes(master_secret))
        self._context: Optional[str] = None

    @property
    def context(self) -> Optional[str]:
        return self._context

    def derive(self, context: str, length: int = 32) -> SecureBuffer:
        self._context = context
        key = derive_key(bytes(self._session_ikm), context, length)
        return SecureBuffer(key)

    def wipe(self) -> None:
        if hasattr(self, "_master_secret"):
            self._master_secret.wipe()
        if hasattr(self, "_session_ikm"):
            for i in range(len(self._session_ikm)):
                self._session_ikm[i] = 0
        self._context = None


class ClipboardManager:
    def __init__(self):
        self._clipboard = None
        self._auto_clear = preferences.get("clipboard_auto", True)
        self._clear_timer: Optional[threading.Timer] = None
        self._copy_lock = threading.Lock()

    def _try_pyperclip(self, text: str) -> bool:
        try:
            import pyperclip

            pyperclip.copy(text)
            self._clipboard = pyperclip
            return True
        except Exception:
            return False

    def _try_xclip(self, text: str) -> bool:
        try:
            import subprocess

            process = subprocess.Popen(
                ["xclip", "-selection", "clipboard"],
                stdin=subprocess.PIPE,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
            )
            process.communicate(input=text.encode())
            self._clipboard = "xclip"
            return process.returncode == 0
        except Exception:
            return False

    def _try_wl_paste(self, text: str) -> bool:
        try:
            import subprocess

            process = subprocess.Popen(
                ["wl-paste"],
                stdin=subprocess.PIPE,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
            )
            process.communicate(input=text.encode())
            self._clipboard = "wl-paste"
            return process.returncode == 0
        except Exception:
            return False

    def _try_pbcopy(self, text: str) -> bool:
        try:
            import subprocess

            process = subprocess.Popen(
                ["pbcopy"],
                stdin=subprocess.PIPE,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
            )
            process.communicate(input=text.encode())
            self._clipboard = "pbcopy"
            return process.returncode == 0
        except Exception:
            return False

    def copy(self, text: str) -> bool:
        with self._copy_lock:
            if self._clear_timer:
                self._clear_timer.cancel()

            if self._try_pyperclip(text):
                if self._auto_clear:
                    self._schedule_clear()
                return True

            if sys.platform == "darwin":
                if self._try_pbcopy(text):
                    if self._auto_clear:
                        self._schedule_clear()
                    return True

            if self._try_xclip(text):
                if self._auto_clear:
                    self._schedule_clear()
                return True

            if self._try_wl_paste(text):
                if self._auto_clear:
                    self._schedule_clear()
                return True

            return False

    def _schedule_clear(self, delay: float = 20.0) -> None:
        self._clear_timer = threading.Timer(delay, self._clear_clipboard)
        self._clear_timer.daemon = True
        self._clear_timer.start()

    def _clear_clipboard(self) -> None:
        with self._copy_lock:
            try:
                if self._clipboard == "xclip":
                    import subprocess

                    subprocess.run(
                        ["xclip", "-selection", "clipboard", "-i", "/dev/null"],
                        stdout=subprocess.DEVNULL,
                        stderr=subprocess.DEVNULL,
                    )
                elif self._clipboard == "wl-paste":
                    import subprocess

                    subprocess.run(
                        ["wl-copy", "--clear"],
                        stdout=subprocess.DEVNULL,
                        stderr=subprocess.DEVNULL,
                    )
                elif self._clipboard == "pbcopy":
                    import subprocess

                    subprocess.run(
                        ["pbcopy"],
                        stdin=subprocess.DEVNULL,
                        stdout=subprocess.DEVNULL,
                        stderr=subprocess.DEVNULL,
                    )
                elif hasattr(self._clipboard, "copy"):
                    try:
                        self._clipboard.copy("")
                    except Exception:
                        pass
            except Exception:
                pass

    def toggle_auto_clear(self) -> bool:
        self._auto_clear = not self._auto_clear
        preferences.set("clipboard_auto", self._auto_clear)
        return self._auto_clear

    @property
    def auto_clear(self) -> bool:
        return self._auto_clear


def standardize_password(key_hex: str, length: int) -> str:
    key_bytes = bytes.fromhex(key_hex)

    upper_chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    lower_chars = "abcdefghijklmnopqrstuvwxyz"
    number_chars = "0123456789"
    special_chars = "@#$%^&*!"

    all_chars = upper_chars + lower_chars + number_chars + special_chars

    password_chars = []
    for i, b in enumerate(key_bytes):
        if i % 4 == 0:
            password_chars.append(upper_chars[b % len(upper_chars)])
        elif i % 4 == 1:
            password_chars.append(lower_chars[b % len(lower_chars)])
        elif i % 4 == 2:
            password_chars.append(number_chars[b % len(number_chars)])
        else:
            password_chars.append(special_chars[b % len(special_chars)])

    password = "".join(password_chars)

    while len(password) < length:
        for b in key_bytes:
            password += all_chars[b % len(all_chars)]
            if len(password) >= length:
                break

    return password[:length]


def file_picker() -> Optional[str]:
    cwd = os.getcwd()
    items = []
    try:
        for d in os.listdir(cwd):
            if os.path.isdir(d) and not d.startswith("."):
                items.append(d + "/")
        for f in os.listdir(cwd):
            if os.path.isfile(f) and not f.startswith("."):
                items.append(f)
    except OSError:
        pass

    items.sort(key=str.lower)

    if not items:
        print_error("No files in current directory")
        return None

    print(f"\n{ANSI_CYAN}Files in {cwd}:{ANSI_RESET}")
    print(f"{ANSI_YELLOW}{'─' * 50}{ANSI_RESET}")

    for i, item in enumerate(items):
        print(f"  {i + 1}. {item}")

    print(f"{ANSI_YELLOW}{'─' * 50}{ANSI_RESET}")
    print(f"{ANSI_CYAN}Enter number or path (Tab for autocomplete):{ANSI_RESET}")

    while True:
        try:
            choice = input(f"{ANSI_GREEN}vkey>{ANSI_RESET} ").strip()
        except (EOFError, KeyboardInterrupt):
            print()
            return None

        if not choice:
            continue

        if choice.isdigit():
            idx = int(choice) - 1
            if 0 <= idx < len(items):
                selected = items[idx]
            else:
                print_error("Invalid selection")
                continue
        else:
            selected = choice

        if selected.endswith("/"):
            try:
                os.chdir(selected.rstrip("/"))
                return file_picker()
            except OSError:
                print_error(f"Cannot access directory: {selected}")
                continue
        elif os.path.isfile(selected):
            return os.path.abspath(selected)
        elif os.path.isfile(os.path.join(cwd, selected)):
            return os.path.join(cwd, selected)
        else:
            print_error(f"File not found: {selected}")


def crypt_file(
    filepath: str, layers: int = 1, tar: bool = False, context: str = "crypt"
) -> Optional[str]:
    if AESGCM is None:
        print_error("cryptography library required for encryption")
        return None

    if not os.path.isfile(filepath):
        print_error(f"File not found: {filepath}")
        return None

    with open(filepath, "rb") as f:
        data = f.read()

    file_hash = blake3(data).digest(32)
    basename = os.path.basename(filepath)
    layer_files = []

    current_data = data

    for layer in range(layers):
        layer_context = f"{context}:layer{layer}:{file_hash.hex()[:16]}"
        angle_bytes = blake3(file_hash + layer_context.encode()).digest(32)
        angle_int = int.from_bytes(angle_bytes[:4], "big")
        angle = angle_int % 360

        key = derive_key(file_hash, layer_context, 32)
        aesgcm = AESGCM(key)

        nonce = blake3(f"{layer_context}:nonce".encode()).digest(12)
        encrypted = aesgcm.encrypt(nonce, current_data, None)

        mix_hash = blake3(encrypted + layer_context.encode()).digest(16)
        layer_data = mix_hash + encrypted

        layer_filename = f".vkey_layer_{layer}_{basename}"
        with open(layer_filename, "wb") as f:
            f.write(layer_data)

        layer_files.append(layer_filename)
        current_data = layer_data

    if tar:
        import tarfile

        tar_name = f"{basename}.vkey.tar"
        with tarfile.open(tar_name, "w") as tf:
            for lf in layer_files:
                tf.add(lf, arcname=os.path.basename(lf))
                try:
                    os.remove(lf)
                except OSError:
                    pass
        print_success(f"Encrypted to {tar_name} with {layers} layers")
        return tar_name
    else:
        print_success(
            f"Encrypted to {len(layer_files)} layer files: {', '.join(layer_files)}"
        )
        return layer_files


def handle_interrupt(
    session: Optional[VKeySession], clipboard_mgr: ClipboardManager
) -> None:
    print(f"\n{ANSI_RED}Interrupted! Wiping session...{ANSI_RESET}")
    if session:
        session.wipe()
    clipboard_mgr._clear_clipboard()
    print_success("All sensitive data cleared")
    sys.exit(0)


def interactive_mode(file_path: str, master_secret: SecureBuffer) -> None:
    clipboard_mgr = ClipboardManager()
    timeout_enabled = preferences.get("timeout_enabled", False)
    timeout_value = int(preferences.get("timeout_value", 300))

    clear_screen()
    print_banner()

    print_info("Loading innocent file...")
    session = VKeySession(file_path, master_secret)
    h1 = load_innocent_file(file_path)

    print_success(f"File loaded: {os.path.basename(file_path)}")
    print_info(f"H1 (file hash): {h1.hex()[:32]}...")
    print_info(
        f"Session timeout: {'enabled (' + str(timeout_value) + 's)' if timeout_enabled else 'disabled'}"
    )
    print()

    def timeout_handler(signum, frame):
        print(f"\n{ANSI_YELLOW}Timeout reached. Wiping session...{ANSI_RESET}")
        session.wipe()
        print_success("Session wiped")
        sys.exit(0)

    if timeout_enabled:
        signal.signal(signal.SIGALRM, timeout_handler)

    while True:
        if timeout_enabled:
            signal.alarm(timeout_value)

        try:
            user_input = input(f"{ANSI_CYAN}{ANSI_BOLD}vkey>{ANSI_RESET} ")
        except EOFError:
            break
        except KeyboardInterrupt:
            print()
            handle_interrupt(session, clipboard_mgr)

        if not user_input.strip():
            continue

        parts = user_input.strip().split()
        cmd = parts[0]
        args = parts[1:]

        if cmd == "help":
            print(f"""
{ANSI_YELLOW}╔════════════════════════════════════════════════╗
║  COMMANDS                                      ║
╚════════════════════════════════════════════════╝{ANSI_RESET}

  {ANSI_GREEN}<context>{ANSI_RESET}           Derive key from context string
  {ANSI_GREEN}<context> clip{ANSI_RESET}    Derive and copy to clipboard
  {ANSI_GREEN}<context> crypt{ANSI_RESET}   Derive and encrypt file  
  {ANSI_GREEN}length N{ANSI_RESET}         Set password length (or show current)
  {ANSI_GREEN}layers N{ANSI_RESET}         Set encryption layers (no arg = reset to 1)
  {ANSI_GREEN}tar{ANSI_RESET}              Toggle tar bundling
  {ANSI_GREEN}standard{ANSI_RESET}         Toggle standard password filter
  {ANSI_GREEN}clip{ANSI_RESET}             Toggle clipboard auto-clear
  {ANSI_GREEN}prefs{ANSI_RESET}            Show preferences
  {ANSI_GREEN}crypt <file>{ANSI_RESET}     Encrypt file (uses current layers/tar prefs)
  {ANSI_GREEN}clear{ANSI_RESET}            Clear screen
  {ANSI_GREEN}exit{ANSI_RESET}             Exit and wipe session

{ANSI_YELLOW}════════════════════════════════════════════════{ANSI_RESET}
""")
            continue

        if cmd == "clear":
            clear_screen()
            print_banner()
            print_success(f"File loaded: {os.path.basename(file_path)}")
            print_info(
                f"Session timeout: {'enabled (' + str(timeout_value) + 's)' if timeout_enabled else 'disabled'}"
            )
            print()
            continue

        if cmd == "prefs":
            print(preferences.show())
            continue

        if cmd == "set" and len(args) >= 2:
            key = args[0]
            value = args[1]
            if key in ("length", "layers", "timeout_value"):
                preferences.set(key, int(value))
            elif key in ("tar", "timeout_enabled", "clipboard_auto", "standard"):
                preferences.set(key, value.lower() in ("true", "1", "yes", "on"))
            else:
                preferences.set(key, value)
            print_success(f"Set {key} = {value}")
            if key == "timeout_enabled":
                timeout_enabled = preferences.get("timeout_enabled", False)
                if timeout_enabled:
                    signal.signal(signal.SIGALRM, timeout_handler)
            continue

        if cmd == "exit" or cmd == "quit":
            session.wipe()
            clipboard_mgr._clear_clipboard()
            # Clear terminal to remove traces
            clear_screen()
            print(f"{ANSI_GREEN}✓ Session wiped - Terminal cleared{ANSI_RESET}")
            break

        if cmd == "clip":
            new_state = clipboard_mgr.toggle_auto_clear()
            print_info(
                f"Clipboard auto-clear: {'ON (clears after 20s)' if new_state else 'OFF'}"
            )
            continue

        # Handle length command - set or show
        if cmd == "length":
            if args:
                try:
                    new_length = int(args[0])
                    if new_length < 4:
                        print_error("Length must be at least 4")
                    else:
                        preferences.set("length", new_length)
                        preferences.save()
                        print_success(f"Length set to {new_length}")
                except ValueError:
                    print_error("Invalid length value")
            else:
                # Show current length
                current = preferences.get("length", 32)
                print_info(f"Current length: {current} (default: 32)")
            continue

        # Handle layers command - set or reset
        if cmd == "layers":
            if args:
                try:
                    new_layers = int(args[0])
                    if new_layers < 1:
                        print_error("Layers must be at least 1")
                    else:
                        preferences.set("layers", new_layers)
                        preferences.save()
                        print_success(f"Layers set to {new_layers}")
                except ValueError:
                    print_error("Invalid layers value")
            else:
                # Reset to default
                preferences.set("layers", 1)
                preferences.save()
                print_success("Layers reset to default (1)")
            continue

        # Handle tar command - toggle
        if cmd == "tar":
            current = preferences.get("tar", False)
            preferences.set("tar", not current)
            preferences.save()
            print_success(f"tar {'enabled' if not current else 'disabled'}")
            continue

        # Handle standard command - toggle
        if cmd == "standard":
            if args:
                # Set to specific value
                value = args[0].lower() in ("1", "yes", "on", "true", "enable")
                preferences.set("standard", value)
                preferences.save()
                print_success(
                    f"Standard password filter {'enabled' if value else 'disabled'}"
                )
            else:
                # Toggle
                current = preferences.get("standard", True)
                preferences.set("standard", not current)
                preferences.save()
                print_success(
                    f"Standard password filter {'enabled' if not current else 'disabled'}"
                )
            continue

        if cmd == "crypt" and len(args) >= 1:
            crypt_file_path = args[0]
            layers = int(preferences.get("layers", 1))
            use_tar = preferences.get("tar", False)

            if "layers" in args:
                idx = args.index("layers")
                if idx + 1 < len(args):
                    layers = int(args[idx + 1])

            if "tar" in args:
                use_tar = True

            result = crypt_file(crypt_file_path, layers, use_tar)
            if result:
                print_success(f"File encrypted: {result}")

                # Derive and copy key to clipboard
                if os.path.isfile(crypt_file_path):
                    with open(crypt_file_path, "rb") as f:
                        data = f.read()
                    file_hash = blake3(data).digest(32)
                    key_context = f"crypt:{os.path.basename(crypt_file_path)}"
                    key = derive_key(file_hash, key_context, 32)
                    key_hex = bytes(key).hex()

                    if clipboard_mgr.copy(key_hex):
                        if clipboard_mgr.auto_clear:
                            print_success("Key copied to clipboard! Clearing in 20s...")
                        else:
                            print_success("Key copied to clipboard!")
            continue

        do_clip = "clip" in args or "-clip" in parts
        do_crypt = "crypt" in args or "-crypt" in parts
        do_layers = False
        custom_layers = None

        for i, arg in enumerate(args):
            if arg == "layers" and i + 1 < len(args):
                try:
                    custom_layers = int(args[i + 1])
                    do_layers = True
                except ValueError:
                    pass

        if do_crypt:
            crypt_result = crypt_file(
                file_path, int(preferences.get("layers", 1)), False, cmd
            )
            if crypt_result:
                print_success(f"Encrypted: {crypt_result}")
            continue

        key_length = int(preferences.get("length", 32))
        context = cmd

        if do_layers and custom_layers is not None:
            key_length = custom_layers

        key = session.derive(context, key_length)
        key_bytes = bytes(key)

        use_standard = preferences.get("standard", True)
        if use_standard:
            password_str = standardize_password(key_bytes.hex(), key_length)
            key_bytes = password_str.encode()
            print_key(key_bytes, context, password_str)
        else:
            print_key(key_bytes, context)

        if do_clip:
            if clipboard_mgr.copy(key_bytes.hex()):
                if clipboard_mgr.auto_clear:
                    print_success("Copied to clipboard! Clearing in 20s...")
                else:
                    print_success("Copied to clipboard!")
        else:
            print_info("Use 'clip' to copy to clipboard")

        key.wipe()


def run_non_interactive(args) -> int:
    password = getpass.getpass(f"{ANSI_CYAN}Enter master secret: {ANSI_RESET}")
    master_secret = SecureBuffer(password.encode())

    session = VKeySession(args.file, master_secret)

    key = session.derive(args.context, args.length)
    key_hex = bytes(key).hex()

    # Apply password standards filter if requested
    if getattr(args, "standard", False):
        key_hex = standardize_password(key_hex, args.length)

    if args.crypt:
        result = crypt_file(args.file, args.layers, args.tar)
        if result:
            print_success(f"Encrypted: {result}")
    else:
        print(key_hex)

        if args.clip:
            clipboard_mgr = ClipboardManager()
            if clipboard_mgr.copy(key_hex):
                print_success("Copied to clipboard!")

    key.wipe()
    session.wipe()

    return 0


def main(args=None) -> int:
    if args is None:
        parser = argparse.ArgumentParser(
            prog="vkey", description="Generate keys from volumetric signatures"
        )
        parser.add_argument(
            "-f", "--file", help="Path to 'Innocent File' (entropy anchor)"
        )
        parser.add_argument("-c", "--context", help="Context string")
        parser.add_argument(
            "-l",
            "--length",
            type=int,
            default=32,
            help="Output key length (default: 32)",
        )
        parser.add_argument(
            "-layers", type=int, default=1, help="Number of encryption layers"
        )
        parser.add_argument("-tar", action="store_true", help="Bundle with tar")
        parser.add_argument(
            "-clip", action="store_true", help="Copy result to clipboard"
        )
        parser.add_argument(
            "-timeout",
            type=int,
            default=0,
            help="Enable timeout with seconds (0 = disabled)",
        )
        parser.add_argument("-crypt", action="store_true", help="Encrypt mode")
        parser.add_argument(
            "-s", "--session", action="store_true", help="Interactive mode"
        )
        parser.add_argument(
            "--standard", action="store_true", help="Apply password standards filter"
        )
        args = parser.parse_args()

    if args.timeout:
        preferences.set("timeout_enabled", True)
        preferences.set("timeout_value", args.timeout)

    has_required = bool(args.context and args.file)
    is_interactive = not has_required or args.session

    if is_interactive:
        clear_screen()
        print_banner()

        file_path = None
        if args.file and os.path.isfile(args.file):
            file_path = args.file
            print_info(f"Using file: {file_path}")

        if not file_path:
            print_info("Select a file...")
            file_path = file_picker()

        if not file_path or not os.path.isfile(file_path):
            print_error("No valid file selected")
            return 1

        password = getpass.getpass(f"{ANSI_CYAN}Enter master secret: {ANSI_RESET}")
        if not password:
            print_error("Master secret required")
            return 1

        master_secret = SecureBuffer(password.encode())
        interactive_mode(file_path, master_secret)

        return 0
    else:
        if not args.file:
            print_error("-f/--file is required in non-interactive mode")
            return 1

        if not os.path.isfile(args.file):
            print_error(f"File not found: {args.file}")
            return 1

        if not args.context:
            print_error("-c/--context is required in non-interactive mode")
            return 1

        return run_non_interactive(args)


def vkey_main() -> int:
    """Standalone entry point for vkey command."""
    return main()


if __name__ == "__main__":
    vkey_main()
