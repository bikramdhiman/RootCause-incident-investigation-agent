import json
import threading
import urllib.error
import urllib.request

import pytest

from rootcause.api.stub import make_server


@pytest.fixture
def stub(tmp_path):
    server = make_server(0, tmp_path)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    yield f"http://127.0.0.1:{server.server_address[1]}", tmp_path
    server.shutdown()
    server.server_close()


def post(url: str, body: bytes) -> int:
    try:
        with urllib.request.urlopen(urllib.request.Request(url, data=body), timeout=5) as response:
            return response.status
    except urllib.error.HTTPError as error:
        return error.code


def test_an_alert_is_saved(stub):
    url, out = stub
    alert = {"status": "firing", "alerts": [{"labels": {"alertname": "ServiceDown", "service": "payment"}}]}
    assert post(f"{url}/api/v1/alerts", json.dumps(alert).encode()) == 202
    [saved] = out.glob("*.json")
    assert json.loads(saved.read_text(encoding="utf-8")) == alert


@pytest.mark.parametrize(
    ("path", "body", "status"),
    [
        ("/api/v1/alerts", b"not json", 400),
        ("/api/v1/alerts", b"[1]", 400),
        ("/other", b"{}", 404),
    ],
)
def test_bad_requests_are_refused_and_nothing_is_saved(stub, path, body, status):
    url, out = stub
    assert post(url + path, body) == status
    assert list(out.glob("*.json")) == []
