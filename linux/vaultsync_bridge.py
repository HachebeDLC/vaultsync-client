#!/usr/bin/env python3
"""
VaultSync Bridge Daemon
Serves the Decky plugin HTTP API at localhost:5437 as a headless systemd user service.
Reads configuration from the Flutter app's SharedPreferences JSON and its 0600
credentials.json (tokens, master key) — no GUI required.
"""

import asyncio
import base64
import hashlib
import hmac
import json
import logging
import os
import re
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from typing import Any, Dict, List, Optional

import requests
from aiohttp import web
from cryptography.hazmat.backends import default_backend
from cryptography.hazmat.primitives import hashes, padding
from cryptography.exceptions import InvalidTag
from cryptography.hazmat.primitives.ciphers import Cipher, algorithms, modes
from cryptography.hazmat.primitives.ciphers.aead import AESGCM

# ---------------------------------------------------------------------------
# Constants
# ---------------------------------------------------------------------------

BRIDGE_PORT = 5437
# Flutter inside a Flatpak sandbox writes prefs to ~/.var/app/<id>/data/...
# The bridge runs outside the sandbox, so check both locations.
_FLATPAK_PREFS = Path.home() / ".var/app/com.vaultsync.app/data/com.vaultsync.app/shared_preferences.json"
_DIRECT_PREFS  = Path.home() / ".local/share/com.vaultsync.app/shared_preferences.json"

MAGIC = b"NEOSYNC"
MAGIC_V2 = b"NEOSYN2"
IV_SIZE = 16
V2_NONCE_SIZE = 12
V2_OVERHEAD = 7 + V2_NONCE_SIZE + 16  # magic + nonce + GCM tag
# Block formats the bridge reads, sent on every request (see the server's
# app/services/crypto_format.py): format 2 is only written once no client
# without it is in use.
CRYPTO_CAPABILITY = {"x-vaultsync-crypto": "1,2"}
SMALL_BLOCK_SIZE = 256 * 1024
LARGE_BLOCK_SIZE = 1024 * 1024
BLOCK_THRESHOLD = 10 * 1024 * 1024

DEVICE_NAME = "Steam Deck"

# ---------------------------------------------------------------------------
# Logging
# ---------------------------------------------------------------------------

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [VaultSync Bridge] %(levelname)s %(message)s",
    stream=sys.stdout,
)
log = logging.getLogger("bridge")

# ---------------------------------------------------------------------------
# SharedPreferences reader
# ---------------------------------------------------------------------------

def _prefs_path() -> Path:
    return _FLATPAK_PREFS if _FLATPAK_PREFS.exists() else _DIRECT_PREFS


def read_prefs() -> Dict:
    try:
        with open(_prefs_path()) as f:
            return json.load(f)
    except FileNotFoundError:
        return {}
    except Exception as e:
        log.warning(f"Could not read prefs: {e}")
        return {}


# ---------------------------------------------------------------------------
# Credentials (written by the app's LinuxCredentialStore)
# ---------------------------------------------------------------------------

CREDENTIALS_FILE = "credentials.json"


def _credentials_path() -> Path:
    """credentials.json lives next to shared_preferences.json: both are in
    the app's application support directory."""
    return _prefs_path().with_name(CREDENTIALS_FILE)


def read_credentials() -> Dict[str, str]:
    try:
        with open(_credentials_path()) as f:
            data = json.load(f)
        return {str(k): str(v) for k, v in data.items()} if isinstance(data, dict) else {}
    except FileNotFoundError:
        return {}
    except Exception as e:
        log.warning(f"Could not read credentials: {e}")
        return {}


def update_credentials(**values: str) -> None:
    """Merges `values` into the credentials file, keeping it 0600.

    The temp file is created 0600 before anything is written to it, then
    renamed over the real one, so the secrets are never readable by other users
    and a crash never leaves a half-written file.
    """
    path = _credentials_path()
    current = read_credentials()
    current.update(values)
    tmp = path.with_name(path.name + ".bridge.tmp")
    fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    try:
        os.fchmod(fd, 0o600)  # O_CREAT's mode does not apply to an existing file
        with os.fdopen(fd, "w") as f:
            fd = None
            json.dump(current, f)
            f.flush()
            os.fsync(f.fileno())
        os.replace(tmp, path)
    finally:
        if fd is not None:
            os.close(fd)
        if tmp.exists():
            tmp.unlink()


def get_pref(prefs: Dict, key: str, default=None):
    """Flutter shared_preferences on Linux prefixes keys with 'flutter.'"""
    return prefs.get(f"flutter.{key}", prefs.get(key, default))


def get_systems(prefs: Dict) -> Dict[str, str]:
    """Returns {system_id: local_path} from shared prefs."""
    result = {}
    for k, v in prefs.items():
        # keys are stored as 'flutter.system_path_<id>'
        bare = k[len("flutter."):] if k.startswith("flutter.") else k
        if bare.startswith("system_path_"):
            sid = bare[len("system_path_"):]
            path = v if isinstance(v, str) else None
            if path:
                result[sid] = path
    return result

# ---------------------------------------------------------------------------
# Crypto (must match Flutter app / vaultsync_client.py)
# ---------------------------------------------------------------------------

def _block_size(file_size: int) -> int:
    return LARGE_BLOCK_SIZE if file_size >= BLOCK_THRESHOLD else SMALL_BLOCK_SIZE


def _enc_block_size(file_size: int, fmt: int = 1) -> int:
    if fmt == 2:
        return _block_size(file_size) + V2_OVERHEAD
    return _block_size(file_size) + len(MAGIC) + IV_SIZE + 16  # 16 = PKCS7 overhead


def _v2_keys(key: bytes):
    k = key[:32]
    return (hmac.new(k, b"vaultsync/v2/enc", hashlib.sha256).digest(),
            hmac.new(k, b"vaultsync/v2/nonce", hashlib.sha256).digest())


def encrypt_block_v2(data: bytes, key: bytes, index: int) -> bytes:
    """Block format 2 (NEOSYN2): magic + nonce + AES-256-GCM ciphertext + tag.

    Same construction as the server's app/services/block_crypto.py (the
    reference) and the app: keys derived with HMAC-SHA256, a convergent nonce
    HMAC(K_nonce, index || plaintext)[:12], and magic || index as AAD, so a
    block that is changed or moved fails to decrypt.
    """
    k_enc, k_nonce = _v2_keys(key)
    idx = int(index).to_bytes(8, "big")
    nonce = hmac.new(k_nonce, idx + data, hashlib.sha256).digest()[:V2_NONCE_SIZE]
    return MAGIC_V2 + nonce + AESGCM(k_enc).encrypt(nonce, data, MAGIC_V2 + idx)


def encrypt_block(data: bytes, key: bytes, index: int = 0, fmt: int = 1) -> bytes:
    if fmt == 2:
        return encrypt_block_v2(data, key, index)
    iv = hashlib.md5(data).digest()
    cipher = Cipher(algorithms.AES(key), modes.CBC(iv), backend=default_backend())
    enc = cipher.encryptor()
    padder = padding.PKCS7(128).padder()
    padded = padder.update(data) + padder.finalize()
    return MAGIC + iv + enc.update(padded) + enc.finalize()


def decrypt_block(data: bytes, key: bytes, index: int = 0) -> bytes:
    """Decrypts one block of either format, or raises. [index] is the block's
    position in the file, which format 2 authenticates.

    It used to return the block unchanged when the header was missing or
    decryption failed, so a wrong key or a damaged blob was written to disk
    as raw ciphertext in place of the save: the silent corruption the Android
    client's CryptoEngine.decryptBlock stopped allowing. download_file writes
    to a temp file, so raising here leaves the existing save untouched.
    """
    if data.startswith(MAGIC_V2):
        if len(data) < V2_OVERHEAD:
            raise ValueError("Format 2 block too short")
        k_enc, _ = _v2_keys(key)
        try:
            return AESGCM(k_enc).decrypt(
                data[7:7 + V2_NONCE_SIZE], data[7 + V2_NONCE_SIZE:],
                MAGIC_V2 + int(index).to_bytes(8, "big"))
        except InvalidTag as e:
            raise ValueError(
                f"Block {index} failed authentication (changed, moved, or wrong master key)") from e
    if len(data) < len(MAGIC) + IV_SIZE + 16 or not data.startswith(MAGIC):
        raise ValueError("Not a VaultSync encrypted block (missing header or too short)")
    iv = data[len(MAGIC): len(MAGIC) + IV_SIZE]
    ct = data[len(MAGIC) + IV_SIZE:]
    cipher = Cipher(algorithms.AES(key), modes.CBC(iv), backend=default_backend())
    dec = cipher.decryptor()
    try:
        raw = dec.update(ct) + dec.finalize()
        unpadder = padding.PKCS7(128).unpadder()
        return unpadder.update(raw) + unpadder.finalize()
    except ValueError as e:
        raise ValueError(f"Could not decrypt block (wrong master key or damaged file): {e}") from e


def file_hashes(local_path: str, key: bytes, fmt: int = 1):
    """(file hash, block hashes) in the format the app uses on every platform.

    File hash: SHA-256 of the SHA-256 of the plaintext (hex). Block hashes:
    SHA-256 of each *encrypted* block, which is what the server stores and
    compares in /blocks/check. The bridge used to send a single SHA-256 and
    plaintext block hashes: no block ever matched, so every upload re-sent the
    whole file, and the app saw a different hash after each bridge upload and
    uploaded the same save again.
    """
    file_size = os.path.getsize(local_path)
    bsize = _block_size(file_size)
    sha = hashlib.sha256()
    block_hashes = []
    with open(local_path, "rb") as f:
        while True:
            chunk = f.read(bsize)
            if not chunk:
                break
            sha.update(chunk)
            block_hashes.append(
                hashlib.sha256(encrypt_block(chunk, key, len(block_hashes), fmt)).hexdigest())
    return hashlib.sha256(sha.digest()).hexdigest(), block_hashes

# ---------------------------------------------------------------------------
# Path resolver  (mirrors sync_path_resolver.dart)
# ---------------------------------------------------------------------------

def _cloud_rel_switch(parts: List[str]) -> str:
    title_idx = next(
        (i for i, p in enumerate(parts) if re.match(r"^0100[0-9A-Fa-f]{12}$", p)), -1
    )
    if title_idx == -1:
        return ""
    profile_re = re.compile(r"^[0-9A-Fa-f]{32}$")
    if not any(profile_re.match(parts[i]) for i in range(title_idx)):
        return ""
    return "/".join(parts[title_idx:])


def _cloud_rel_ps2(parts: List[str], local_rel: str) -> str:
    anchors = {"memcards", "memcard", "sstates", "gamesettings"}
    for i in range(len(parts) - 1, -1, -1):
        if parts[i].lower() in anchors:
            return "/".join(parts[i:])
    return local_rel


def _cloud_rel_wii(parts: List[str]) -> str:
    for i in range(len(parts) - 1, -1, -1):
        if parts[i].lower() == "title" and i < len(parts) - 1:
            return "/".join(parts[i + 1:])
    return ""


def _cloud_rel_gc(parts: List[str], local_rel: str) -> str:
    for i, p in enumerate(parts):
        if p.lower() == "gc":
            return "/".join(parts[i:])
    return "GC/" + local_rel


def _cloud_rel_dolphin(parts: List[str], local_rel: str) -> str:
    if "/wii/title/" in local_rel.lower():
        for i, p in enumerate(parts):
            if p.lower() == "title" and i < len(parts) - 1:
                return "/".join(parts[i + 1:])
    for i, p in enumerate(parts):
        if p.lower() == "gc":
            return "/".join(parts[i:])
    return local_rel


def _cloud_rel_3ds(parts: List[str], local_rel: str) -> str:
    try:
        ti = parts.index("00040000")
        if ti < len(parts) - 1:
            return "saves/" + "/".join(parts[ti + 1:])
    except ValueError:
        pass
    return "saves/" + local_rel


def _cloud_rel_psp(parts: List[str], local_rel: str) -> str:
    anchors = {"savedata", "ppsspp_state"}
    for i, p in enumerate(parts):
        if p.lower() in anchors:
            return "/".join(parts[i:])
    return local_rel


def get_cloud_rel_path(system_id: str, local_rel: str) -> str:
    sid = system_id.lower()
    parts = local_rel.replace("\\", "/").split("/")

    if sid in ("switch", "eden"):
        return _cloud_rel_switch(parts)
    if sid in ("ps2", "aethersx2", "nethersx2", "pcsx2", "duckstation"):
        return _cloud_rel_ps2(parts, local_rel)
    if sid == "wii":
        return _cloud_rel_wii(parts)
    if sid == "gc":
        return _cloud_rel_gc(parts, local_rel)
    if sid == "dolphin":
        return _cloud_rel_dolphin(parts, local_rel)
    if sid in ("3ds", "citra", "azahar"):
        return _cloud_rel_3ds(parts, local_rel)
    if sid in ("psp", "ppsspp"):
        return _cloud_rel_psp(parts, local_rel)
    return local_rel


def cloud_prefix_for(system_id: str, local_path: str) -> str:
    if system_id.lower() == "eden":
        return "switch"
    if "retroarch" in local_path.lower():
        return "RetroArch"
    return system_id

# ---------------------------------------------------------------------------
# Sync client  (synchronous — runs in executor)
# ---------------------------------------------------------------------------

class SyncClient:
    def __init__(self):
        self.session = requests.Session()
        self.session.headers.update(CRYPTO_CAPABILITY)
        self._write_format: Optional[int] = None
        self._write_format_at = 0.0
        self._base_url: Optional[str] = None
        self._token: Optional[str] = None
        self._refresh_token: Optional[str] = None
        self._master_key: Optional[bytes] = None

    def reload(self):
        prefs = read_prefs()
        creds = read_credentials()
        self._base_url = (get_pref(prefs, "api_base_url") or "").rstrip("/") or None
        self._token = creds.get("auth_token")
        self._refresh_token = creds.get("refresh_token")
        self._master_key = None
        mk_b64 = creds.get("master_key")
        if mk_b64:
            try:
                # base64url, pad to multiple of 4
                padded = mk_b64 + "=" * (-len(mk_b64) % 4)
                self._master_key = base64.urlsafe_b64decode(padded)
            except Exception:
                self._master_key = None
        if self._token:
            self.session.headers.update({"Authorization": f"Bearer {self._token}"})

    def _refresh(self) -> bool:
        # The app shares this session and may have rotated the refresh token
        # since the last reload; the old one is revoked once it is used.
        self._refresh_token = read_credentials().get("refresh_token") or self._refresh_token
        if not self._refresh_token or not self._base_url:
            return False
        try:
            res = self.session.post(
                f"{self._base_url}/refresh",
                json={"refresh_token": self._refresh_token},
                headers={"Content-Type": "application/json"},
                timeout=10,
            )
            if res.status_code == 200:
                data = res.json()
                self._token = data["token"]
                if "refresh_token" in data:
                    self._refresh_token = data["refresh_token"]
                self.session.headers.update({"Authorization": f"Bearer {self._token}"})
                # Write the new pair back: the server revoked the refresh
                # token just used, so the app needs the new one to stay
                # signed in (it re-reads the file when its own copy is refused).
                try:
                    update_credentials(auth_token=self._token, refresh_token=self._refresh_token)
                except Exception as e:
                    log.error(f"Could not save refreshed tokens: {e}")
                return True
            return False
        except Exception as e:
            log.error(f"Token refresh failed: {e}")
            return False

    def _get(self, endpoint: str, **kwargs):
        res = self.session.get(f"{self._base_url}{endpoint}", **kwargs)
        if res.status_code == 401 and self._refresh():
            res = self.session.get(f"{self._base_url}{endpoint}", **kwargs)
        return res

    def _post(self, endpoint: str, **kwargs):
        res = self.session.post(f"{self._base_url}{endpoint}", **kwargs)
        if res.status_code == 401 and self._refresh():
            res = self.session.post(f"{self._base_url}{endpoint}", **kwargs)
        return res

    def get_remote_files(self, prefix: str) -> List[Dict]:
        if not self._base_url:
            return []
        all_files = []
        cursor = None
        while True:
            params: Dict[str, Any] = {"prefix": prefix, "limit": 1000}
            if cursor:
                params["after"] = cursor
            try:
                res = self._get("/api/v1/files", params=params, timeout=15)
                if res.status_code != 200:
                    break
                data = res.json()
                all_files.extend(data.get("files", []))
                cursor = data.get("next_cursor")
                if not cursor:
                    break
            except Exception as e:
                log.error(f"get_remote_files error: {e}")
                break
        return all_files

    def get_conflicts(self) -> List[Dict]:
        if not self._base_url:
            return []
        try:
            res = self._get("/api/v1/conflicts", timeout=10)
            if res.status_code == 200:
                return res.json().get("conflicts", [])
        except Exception as e:
            log.error(f"get_conflicts error: {e}")
        return []

    def write_format(self) -> int:
        """Block format the server wants uploads in (GET /api/v1/crypto),
        asked at most every ten minutes; 1 on any failure (older server)."""
        if self._write_format is not None and time.time() - self._write_format_at < 600:
            return self._write_format
        fmt = 1
        try:
            res = self._get("/api/v1/crypto", timeout=10)
            if res.status_code == 200 and res.json().get("write_format") == 2:
                fmt = 2
        except Exception as e:
            log.info(f"Could not ask the server for its block format, writing format 1: {e}")
        self._write_format, self._write_format_at = fmt, time.time()
        return fmt

    def upload_file(self, local_path: str, remote_path: str, progress_cb=None):
        key = self._master_key
        if not key:
            raise RuntimeError("Master key not available")
        file_size = os.path.getsize(local_path)
        updated_at = int(os.path.getmtime(local_path) * 1000)
        fmt = self.write_format()
        bsize = _block_size(file_size)
        enc_bsize = _enc_block_size(file_size, fmt)

        file_hash, block_hashes = file_hashes(local_path, key, fmt)

        dirty_indices = None
        if block_hashes:
            try:
                # The server reports every block missing when its copy is in
                # another format, so a file changing format is sent whole.
                res = self._post(
                    "/api/v1/blocks/check",
                    json={"path": remote_path, "blocks": block_hashes, "format": fmt},
                    timeout=15,
                )
                if res.status_code == 200:
                    missing = res.json().get("missing")
                    if missing is not None and len(missing) == 0:
                        return  # already up to date
                    dirty_indices = missing
            except Exception:
                pass

        if file_size > 0:
            with open(local_path, "rb") as f:
                idx = 0
                while True:
                    chunk = f.read(bsize)
                    if not chunk:
                        break
                    if dirty_indices is None or idx in dirty_indices:
                        enc = encrypt_block(chunk, key, idx, fmt)
                        headers = {
                            "x-vaultsync-path": remote_path,
                            "x-vaultsync-index": str(idx),
                            "x-vaultsync-offset": str(idx * enc_bsize),
                            "Content-Type": "application/octet-stream",
                        }
                        self._post("/api/v1/upload", data=enc, headers=headers, timeout=60).raise_for_status()
                    idx += 1

        self._post("/api/v1/upload/finalize", json={
            "path": remote_path,
            "hash": file_hash,
            "size": file_size,
            "updated_at": updated_at,
            "device_name": DEVICE_NAME,
        }, timeout=15).raise_for_status()

    def download_file(self, remote_path: str, local_path: str, file_size: int):
        key = self._master_key
        if not key:
            raise RuntimeError("Master key not available")
        os.makedirs(os.path.dirname(local_path) or ".", exist_ok=True)
        if file_size == 0:
            open(local_path, "wb").close()
            return

        res = self._post(
            "/api/v1/download",
            json={"filename": remote_path},
            stream=True,
            timeout=120,
        )
        res.raise_for_status()
        # The stream's block size depends on the stored blob's format; servers
        # from before format 2 don't send the header and only store format 1.
        fmt = 2 if str(res.headers.get("x-vaultsync-format")) == "2" else 1
        enc_bsize = _enc_block_size(file_size, fmt)

        tmp = local_path + ".vstmp"
        try:
            with open(tmp, "wb") as f:
                buf = b""
                index = 0
                for chunk in res.iter_content(chunk_size=min(file_size + 1024, 1024 * 1024)):
                    buf += chunk
                    while len(buf) >= enc_bsize:
                        block, buf = buf[:enc_bsize], buf[enc_bsize:]
                        f.write(decrypt_block(block, key, index))
                        index += 1
                if buf:
                    f.write(decrypt_block(buf, key, index))
                f.flush()
                os.fsync(f.fileno())
            if os.path.exists(local_path):
                os.remove(local_path)
            os.rename(tmp, local_path)
        except Exception:
            if os.path.exists(tmp):
                os.remove(tmp)
            raise

    def _classify_file(
        self, key: str, prefix: str, local_files: Dict[str, Dict], remote_files: Dict[str, Dict]
    ) -> Optional[Dict]:
        cloud_rel = key[len(prefix) + 1:]
        name = cloud_rel.split("/")[-1]
        lf = local_files.get(key)
        rf = remote_files.get(key)
        if lf and not rf:
            status = "local_only"
        elif rf and not lf:
            status = "remote_only"
        elif lf["size"] == rf["size"] and abs(lf["mtime"] - rf["updated_at"]) <= 2000:
            return None  # in sync — omit
        elif lf["mtime"] > rf["updated_at"]:
            status = "local_newer"
        else:
            status = "remote_newer"
        ext = name.rsplit(".", 1)[-1].lower() if "." in name else ""
        file_type = "state" if ext in ("state", "sta") else "save"
        return {"relPath": cloud_rel, "name": name, "status": status, "type": file_type}

    def compute_diff(
        self, system_id: str, local_path: str, prefix: str
    ) -> List[Dict]:
        remote_files = {f["path"]: f for f in self.get_remote_files(prefix)}
        local_files: Dict[str, Dict] = {}
        if os.path.isdir(local_path):
            for root, _, files in os.walk(local_path):
                for fname in files:
                    if fname.endswith(".vstmp"):
                        continue
                    abs_path = os.path.join(root, fname)
                    rel = os.path.relpath(abs_path, local_path).replace("\\", "/")
                    cloud_rel = get_cloud_rel_path(system_id, rel)
                    if not cloud_rel:
                        continue
                    local_files[f"{prefix}/{cloud_rel}"] = {
                        "rel": cloud_rel,
                        "size": os.path.getsize(abs_path),
                        "mtime": int(os.path.getmtime(abs_path) * 1000),
                    }
        result = []
        for key in sorted(set(local_files) | set(remote_files)):
            if not key.startswith(prefix + "/"):
                continue
            entry = self._classify_file(key, prefix, local_files, remote_files)
            if entry is not None:
                result.append(entry)
        return result

    def _scan_local_files(
        self, system_id: str, local_path: str, prefix: str
    ) -> Dict[str, Dict]:
        local_files: Dict[str, Dict] = {}
        for root, _, files in os.walk(local_path):
            for fname in files:
                if fname.endswith(".vstmp"):
                    continue
                abs_path = os.path.join(root, fname)
                rel = os.path.relpath(abs_path, local_path).replace("\\", "/")
                cloud_rel = get_cloud_rel_path(system_id, rel)
                if not cloud_rel:
                    continue
                local_files[f"{prefix}/{cloud_rel}"] = {
                    "abs_path": abs_path,
                    "size": os.path.getsize(abs_path),
                    "mtime": int(os.path.getmtime(abs_path) * 1000),
                }
        return local_files

    def _upload_changed(
        self,
        local_files: Dict[str, Dict],
        remote_files: Dict[str, Dict],
        prog,
    ) -> List[str]:
        errors: List[str] = []
        for rkey, lf in local_files.items():
            rf = remote_files.get(rkey)
            if rf is None or lf["size"] != rf["size"] or abs(lf["mtime"] - rf["updated_at"]) > 2000:
                prog(f"Uploading {rkey.split('/')[-1]}...")
                try:
                    self.upload_file(lf["abs_path"], rkey)
                except Exception as e:
                    errors.append(f"Upload {rkey}: {e}")
                    log.error(errors[-1])
        return errors

    def _download_missing(
        self,
        local_files: Dict[str, Dict],
        remote_files: Dict[str, Dict],
        prefix: str,
        local_path: str,
        prog,
    ) -> List[str]:
        errors: List[str] = []
        for rkey, rf in remote_files.items():
            if not rkey.startswith(prefix + "/"):
                continue
            if rkey in local_files:
                continue
            cloud_rel = rkey[len(prefix) + 1:]
            dest = os.path.join(local_path, cloud_rel)
            prog(f"Downloading {rkey.split('/')[-1]}...")
            try:
                self.download_file(rkey, dest, rf["size"])
                os.utime(dest, (rf["updated_at"] / 1000,) * 2)
            except Exception as e:
                errors.append(f"Download {rkey}: {e}")
                log.error(errors[-1])
        return errors

    def sync_system(self, system_id: str, local_path: str, progress_cb=None) -> str:
        def prog(msg):
            if progress_cb:
                progress_cb(msg)
            log.info(f"[{system_id}] {msg}")

        if not os.path.isdir(local_path):
            return f"Path not found: {local_path}"

        prefix = cloud_prefix_for(system_id, local_path)
        prog("Fetching remote files...")

        try:
            remote_files = {f["path"]: f for f in self.get_remote_files(prefix)}
        except Exception as e:
            return f"Failed to fetch remote files: {e}"

        local_files = self._scan_local_files(system_id, local_path, prefix)
        errors = self._upload_changed(local_files, remote_files, prog)
        errors += self._download_missing(local_files, remote_files, prefix, local_path, prog)

        return "Sync complete" if not errors else f"Sync finished with {len(errors)} error(s)"

# ---------------------------------------------------------------------------
# Bridge daemon
# ---------------------------------------------------------------------------

class BridgeDaemon:
    def __init__(self):
        self._client = SyncClient()
        self._executor = ThreadPoolExecutor(max_workers=1, thread_name_prefix="sync")
        self._sync_task: Optional[asyncio.Task] = None
        self._is_syncing = False
        self._last_progress = "Idle"
        self._last_sync_time: Optional[float] = None

    # ---- HTTP handlers ----

    async def _handle_status(self, request: web.Request) -> web.Response:
        return web.json_response({
            "is_syncing": self._is_syncing,
            "is_online": self._client._base_url is not None,
            "last_progress": self._last_progress,
            "last_sync_time": self._last_sync_time,
            "timestamp": time.time(),
        })

    async def _handle_systems(self, request: web.Request) -> web.Response:
        prefs = read_prefs()
        systems = list(get_systems(prefs).keys())
        return web.json_response({"systems": systems})

    async def _handle_conflicts(self, request: web.Request) -> web.Response:
        loop = asyncio.get_running_loop()
        try:
            self._client.reload()
            conflicts = await loop.run_in_executor(self._executor, self._client.get_conflicts)
            return web.json_response({"conflicts": conflicts})
        except Exception as e:
            return web.json_response({"error": str(e)}, status=500)

    async def _handle_system_diff(self, request: web.Request) -> web.Response:
        system_id: str = request.match_info["system_id"]
        loop = asyncio.get_running_loop()
        try:
            self._client.reload()
            prefs = read_prefs()
            systems = get_systems(prefs)
            if system_id not in systems:
                return web.json_response({"error": f"System '{system_id}' not configured"}, status=404)
            local_path = systems[system_id]
            prefix = cloud_prefix_for(system_id, local_path)
            diff = await loop.run_in_executor(
                self._executor,
                lambda: self._client.compute_diff(system_id, local_path, prefix),
            )
            return web.json_response({"diff": diff})
        except Exception as e:
            log.error(f"system_diff error ({system_id}): {e}")
            return web.json_response({"error": str(e)}, status=500)

    async def _handle_sync(self, request: web.Request) -> web.Response:
        system_id: Optional[str] = request.match_info.get("system_id")
        if self._is_syncing:
            return web.json_response({"error": "Sync already in progress"}, status=400)
        self._sync_task = asyncio.create_task(self._run_sync(system_id=system_id))
        return web.json_response({"message": f"Sync triggered{' for ' + system_id if system_id else ''}"})

    # ---- Sync runner ----

    async def _run_sync(self, system_id: Optional[str] = None):
        self._is_syncing = True
        self._last_progress = "Starting sync..."
        loop = asyncio.get_running_loop()
        try:
            self._client.reload()
            if not self._client._base_url:
                self._last_progress = "Server URL not configured — open VaultSync app first"
                return
            if not self._client._master_key:
                self._last_progress = "Master key missing — open VaultSync app and log in first"
                return

            prefs = read_prefs()
            systems = get_systems(prefs)

            targets = (
                {system_id: systems[system_id]}
                if system_id and system_id in systems
                else systems
            )

            for sid, path in targets.items():
                def do_sync(sid=sid, path=path):
                    return self._client.sync_system(
                        sid, path,
                        progress_cb=lambda m: setattr(self, "_last_progress", m),
                    )
                result = await loop.run_in_executor(self._executor, do_sync)
                log.info(f"[{sid}] {result}")

            self._last_sync_time = time.time()
            self._last_progress = "Sync complete"
        except Exception as e:
            self._last_progress = f"Error: {e}"
            log.error(f"Sync failed: {e}")
        finally:
            self._is_syncing = False

    # ---- Application ----

    def build_app(self) -> web.Application:
        app = web.Application()
        app.router.add_get("/status", self._handle_status)
        app.router.add_get("/systems", self._handle_systems)
        app.router.add_get("/systems/{system_id}/diff", self._handle_system_diff)
        app.router.add_get("/conflicts", self._handle_conflicts)
        app.router.add_post("/sync", self._handle_sync)
        app.router.add_post("/sync/{system_id}", self._handle_sync)
        return app

    async def run(self):
        self._client.reload()
        app = self.build_app()
        runner = web.AppRunner(app)
        await runner.setup()
        site = web.TCPSite(runner, "127.0.0.1", BRIDGE_PORT)
        await site.start()
        log.info(f"VaultSync bridge running on 127.0.0.1:{BRIDGE_PORT}")
        if not self._client._base_url:
            log.warning("Server URL not yet configured — open the VaultSync app to configure")
        try:
            await asyncio.Event().wait()  # run forever
        finally:
            await runner.cleanup()
            self._executor.shutdown(wait=False)


if __name__ == "__main__":
    asyncio.run(BridgeDaemon().run())
