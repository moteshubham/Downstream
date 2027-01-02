#!/bin/zsh
set -eu
cd "$(dirname "$0")/.."
mkdir -p .cache .test
swiftc -swift-version 6 -module-cache-path .cache \
    Sources/LinkInput.swift Sources/Video.swift Sources/Downloader.swift Sources/PlaylistReport.swift \
    Sources/Transcript.swift Sources/DownloadDestination.swift Sources/DownloadWorker.swift \
    Sources/Transfer.swift Sources/DownloadQueue.swift Sources/DownloadIssue.swift \
    Tests/Smoke.swift -o .test/smoke
python3 - <<'PY'
import http.server
import os
import socketserver
import subprocess
import threading

clip = subprocess.check_output([
    "ffmpeg", "-v", "error", "-i", "Tests/Fixtures/3600.ts", "-f", "lavfi",
    "-i", "sine=frequency=440:duration=1", "-c:v", "copy", "-c:a", "aac",
    "-movflags", "frag_keyframe+empty_moov", "-f", "mp4", "pipe:1"
])

class Handler(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/sound.mp4":
            self.send_response(200)
            self.send_header("Content-Type", "video/mp4")
            self.send_header("Content-Length", str(len(clip)))
            self.end_headers()
            self.wfile.write(clip)
        elif self.path == "/limited.vtt":
            self.send_error(429)
        elif self.path == "/list.xml":
            with open("Tests/Fixtures/list.xml") as fixture:
                data = fixture.read().replace("18296", str(self.server.server_address[1])).encode()
            self.send_response(200)
            self.send_header("Content-Type", "application/rss+xml")
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)
        else:
            super().do_GET()

    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory="Tests/Fixtures", **kwargs)

    def log_message(self, *_):
        pass

with socketserver.TCPServer(("127.0.0.1", 0), Handler) as server:
    threading.Thread(target=server.serve_forever, daemon=True).start()
    environment = dict(os.environ, TEST_PORT=str(server.server_address[1]))
    try:
        result = subprocess.run([".test/smoke"], env=environment)
    finally:
        server.shutdown()
    raise SystemExit(result.returncode)
PY
