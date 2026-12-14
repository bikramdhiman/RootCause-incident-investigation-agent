"""A stand-in for the alert API: saves every Alertmanager webhook to data/alerts/ and prints one line.

Standard library only. Day 19 replaces it with FastAPI. Run: python -m rootcause.api.stub
"""

import json
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

MAX_BODY = 1_000_000


def describe(payload: dict) -> str:
    """One line per delivery, e.g. 'firing: ServiceDown(payment)'."""
    alerts = ", ".join(
        f"{a.get('labels', {}).get('alertname', '?')}({a.get('labels', {}).get('service', '?')})"
        for a in payload.get("alerts", [])
    )
    return f"{payload.get('status', '?')}: {alerts or 'no alerts'}"


def make_server(port: int, out_dir: Path) -> ThreadingHTTPServer:
    class Handler(BaseHTTPRequestHandler):
        def do_POST(self):
            length = int(self.headers.get("Content-Length") or 0)
            if self.path != "/api/v1/alerts":
                return self._reply(404)
            if not 0 < length <= MAX_BODY:
                return self._reply(400)
            try:
                payload = json.loads(self.rfile.read(length))
                line = describe(payload)
            except (ValueError, AttributeError):
                return self._reply(400)
            out_dir.mkdir(parents=True, exist_ok=True)
            (out_dir / f"{time.time_ns()}.json").write_text(json.dumps(payload, indent=2), encoding="utf-8")
            print(line, flush=True)
            self._reply(202)

        def _reply(self, status: int):
            self.send_response(status)
            self.send_header("Content-Length", "0")
            self.end_headers()

        def log_message(self, *args):
            pass

    return ThreadingHTTPServer(("127.0.0.1", port), Handler)


if __name__ == "__main__":
    server = make_server(8000, Path("data/alerts"))
    print("Waiting for alerts on http://127.0.0.1:8000/api/v1/alerts (Ctrl+C stops)", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        server.server_close()
