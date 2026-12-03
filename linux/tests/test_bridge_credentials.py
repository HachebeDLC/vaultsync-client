"""The Decky bridge shares the app's session through credentials.json.

Run with: python -m pytest linux/tests
"""
import importlib.util
import json
import os
import stat
from pathlib import Path
from unittest.mock import MagicMock

import pytest

_BRIDGE = Path(__file__).resolve().parents[1] / "vaultsync_bridge.py"
_spec = importlib.util.spec_from_file_location("vaultsync_bridge", _BRIDGE)
bridge = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(bridge)


@pytest.fixture
def app_dir(tmp_path, monkeypatch):
    prefs = tmp_path / "shared_preferences.json"
    prefs.write_text(json.dumps({"flutter.api_base_url": "https://vault.example"}))
    monkeypatch.setattr(bridge, "_prefs_path", lambda: prefs)
    return tmp_path


def _write_creds(app_dir, **values):
    (app_dir / "credentials.json").write_text(json.dumps(values))


def test_reload_reads_the_session_from_the_credentials_file(app_dir):
    _write_creds(app_dir, auth_token="tok", refresh_token="ref", master_key="a2V5a2V5a2V5a2V5a2V5a2V5a2V5a2V5a2V5a2V5a2U")
    client = bridge.SyncClient()
    client.reload()

    assert client._base_url == "https://vault.example"
    assert client._token == "tok"
    assert client._refresh_token == "ref"
    assert client._master_key is not None and len(client._master_key) == 32


def test_no_credentials_file_means_no_session(app_dir):
    client = bridge.SyncClient()
    client.reload()
    assert client._token is None and client._master_key is None


def test_update_credentials_keeps_other_keys_and_mode_0600(app_dir):
    _write_creds(app_dir, auth_token="old", refresh_token="old_ref", master_key="mk")
    os.chmod(app_dir / "credentials.json", 0o600)

    bridge.update_credentials(auth_token="new", refresh_token="new_ref")

    path = app_dir / "credentials.json"
    assert json.loads(path.read_text()) == {"auth_token": "new", "refresh_token": "new_ref", "master_key": "mk"}
    assert stat.S_IMODE(path.stat().st_mode) == 0o600
    assert sorted(p.name for p in app_dir.iterdir()) == ["credentials.json", "shared_preferences.json"]


def test_update_credentials_does_not_inherit_a_stale_temp_files_mode(app_dir):
    stale = app_dir / "credentials.json.bridge.tmp"
    stale.write_text("junk")
    os.chmod(stale, 0o644)

    bridge.update_credentials(auth_token="tok")

    assert stat.S_IMODE((app_dir / "credentials.json").stat().st_mode) == 0o600
    assert not stale.exists()


def _response(status, body=None):
    r = MagicMock()
    r.status_code = status
    r.json.return_value = body or {}
    return r


def test_refresh_uses_the_apps_latest_token_and_writes_the_new_pair_back(app_dir):
    _write_creds(app_dir, auth_token="tok", refresh_token="ref1", master_key="mk")
    client = bridge.SyncClient()
    client.reload()

    # Meanwhile the app refreshed: ref1 is revoked, ref2 is current.
    _write_creds(app_dir, auth_token="tok2", refresh_token="ref2", master_key="mk")

    sent = []

    def post(url, json=None, **kwargs):
        sent.append(json["refresh_token"])
        if json["refresh_token"] == "ref2":
            return _response(200, {"token": "tok3", "refresh_token": "ref3"})
        return _response(401)

    client.session.post = post

    assert client._refresh() is True
    assert sent == ["ref2"]
    saved = json.loads((app_dir / "credentials.json").read_text())
    assert saved == {"auth_token": "tok3", "refresh_token": "ref3", "master_key": "mk"}
