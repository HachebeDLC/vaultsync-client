"""Hashes and decryption in the Decky bridge.

Run with: python -m pytest linux/tests
"""
import hashlib
import importlib.util
from pathlib import Path
from unittest.mock import MagicMock

import pytest

_BRIDGE = Path(__file__).resolve().parents[1] / "vaultsync_bridge.py"
_spec = importlib.util.spec_from_file_location("vaultsync_bridge", _BRIDGE)
bridge = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(bridge)

KEY = b"k" * 32
# The app's hash of an empty file (SHA-256 of SHA-256 of nothing); the server
# tests use the same value.
EMPTY_FILE_HASH = "5df6e0e2761359d30a8275058e299fcc0381534545f55cf43e41983f5d4c9456"


def test_file_hash_is_the_apps_double_sha256(tmp_path):
    f = tmp_path / "save.srm"
    data = bytes(range(256)) * 3000  # 768000 bytes: three 256 KB blocks
    f.write_bytes(data)

    file_hash, blocks = bridge.file_hashes(str(f), KEY)

    assert file_hash == hashlib.sha256(hashlib.sha256(data).digest()).hexdigest()
    assert len(blocks) == 3


def test_block_hashes_are_over_the_encrypted_blocks(tmp_path):
    f = tmp_path / "save.srm"
    data = b"S" * (300 * 1024)
    f.write_bytes(data)

    _, blocks = bridge.file_hashes(str(f), KEY)

    bs = bridge.SMALL_BLOCK_SIZE
    expected = [hashlib.sha256(bridge.encrypt_block(data[i:i + bs], KEY)).hexdigest()
                for i in range(0, len(data), bs)]
    assert blocks == expected
    assert blocks[0] != hashlib.sha256(data[:bs]).hexdigest()


def test_empty_file(tmp_path):
    f = tmp_path / "empty.srm"
    f.write_bytes(b"")
    assert bridge.file_hashes(str(f), KEY) == (EMPTY_FILE_HASH, [])


def test_decrypt_roundtrip():
    block = b"payload" * 100
    assert bridge.decrypt_block(bridge.encrypt_block(block, KEY), KEY) == block


@pytest.mark.parametrize("blob", [
    b"plain save data, not encrypted" * 10,
    b"NEOSYNC" + b"\x00" * 10,  # header but too short
])
def test_decrypt_refuses_data_that_is_not_ciphertext(blob):
    with pytest.raises(ValueError):
        bridge.decrypt_block(blob, KEY)


def test_decrypt_refuses_the_wrong_key():
    enc = bridge.encrypt_block(b"x" * 1000, KEY)
    with pytest.raises(ValueError):
        bridge.decrypt_block(enc, b"w" * 32)


def test_failed_download_leaves_the_existing_save_untouched(tmp_path):
    save = tmp_path / "game.srm"
    save.write_bytes(b"good save")
    client = bridge.SyncClient()
    client._master_key = KEY
    client._base_url = "https://vault.example"
    response = MagicMock(status_code=200)
    response.iter_content.return_value = [b"not ciphertext at all" * 20]
    client._post = MagicMock(return_value=response)

    with pytest.raises(ValueError):
        client.download_file("gba/game.srm", str(save), 420)

    assert save.read_bytes() == b"good save"
    assert sorted(p.name for p in tmp_path.iterdir()) == ["game.srm"]
