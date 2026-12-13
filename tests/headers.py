"""Exercise the CLI against a single local HTTP fixture."""
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
from subprocess import run
from tempfile import TemporaryDirectory
from threading import Thread

requests = []


class Fixture(BaseHTTPRequestHandler):
    def do_HEAD(self):
        requests.append(self.path)
        self.send_response(302)
        self.send_header("Location", "/redirect")
        self.send_header("Content-Security-Policy", "default-src 'self'")
        self.send_header("Set-Cookie", "private-cookie")
        self.end_headers()

    def log_message(self, *args):
        pass


with TemporaryDirectory() as directory, HTTPServer(("127.0.0.1", 0), Fixture) as server:
    thread = Thread(target=server.serve_forever, daemon=True)
    thread.start()
    try:
        origin = f"http://127.0.0.1:{server.server_port}"
        path = "/private-path?token=private-token"
        run(["bash", "redsentinel.sh", "headers", "--url", origin + path,
             "--output", directory], check=True, timeout=12)
        report = (Path(directory) / "http-headers.md").read_text()
        assert requests == [path]
        assert origin in report and "private-" not in report
        assert "content-security-policy` | Present" in report
        assert "referrer-policy` | Absent" in report
        assert len(list(Path(directory).iterdir())) == 1
    finally:
        server.shutdown()
        thread.join()
print("Local HTTP tests passed")
