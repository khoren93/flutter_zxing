"""Serves the built self-check and prints each browser's report.

Usage: serve.py <dir> <port> <reports-file> [--isolated]
--isolated sends the COOP/COEP headers that let browsers share memory with
the worker, which gives drift its fastest storage.
"""
import http.server
import pathlib
import sys

root, port, out = sys.argv[1], int(sys.argv[2]), pathlib.Path(sys.argv[3])
isolated = "--isolated" in sys.argv


class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *a, **k):
        super().__init__(*a, directory=root, **k)

    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        if isolated:
            self.send_header("Cross-Origin-Opener-Policy", "same-origin")
            self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        super().end_headers()

    def do_POST(self):
        body = self.rfile.read(int(self.headers.get("Content-Length", 0)))
        with out.open("ab") as f:
            f.write(body + b"\n")
        self.send_response(204)
        self.end_headers()

    def log_message(self, *a):
        pass


http.server.ThreadingHTTPServer(("127.0.0.1", port), Handler).serve_forever()
