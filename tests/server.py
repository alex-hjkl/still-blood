"""Loopback Subsonic fixture. Serves generated silence and logs only endpoint names."""
import base64
import io
import json
import wave
import subprocess
import sys
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlsplit

# 1x1 solid blue PNG for cover art verification.
COVER_PNG = base64.b64decode(
    "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGNgYPgPAAEDAQAIicLsAAAAAElFTkSuQmCC"
)

buffer = io.BytesIO()
with wave.open(buffer, "wb") as audio:
    audio.setparams((1, 2, 8000, 0, "NONE", ""))
    audio.writeframes(bytes(16000 * 30))
liked = set()


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_GET(self):
        url = urlsplit(self.path)
        args = parse_qs(url.query)
        method = url.path.split("/")[-1]
        print(method, flush=True)
        response = {"status": "ok", "version": "1.16.1"}
        if method == "getCoverArt":
            data = COVER_PNG
            self.send_response(200)
            self.send_header("Content-Type", "image/png")
        elif method == "stream":
            data = buffer.getvalue()
            start = int(self.headers.get("Range", "bytes=0-").split("=")[1].split("-")[0])
            self.send_response(206 if start else 200)
            self.send_header("Content-Type", "audio/wav")
            self.send_header("Accept-Ranges", "bytes")
            if start:
                self.send_header("Content-Range", f"bytes {start}-{len(data)-1}/{len(data)}")
            data = data[start:]
        else:
            if method == "search3":
                offset = int(args["songOffset"][0])
                songs = [dict(id=str(n), title=f"Test track {n}", artist="Loopback",
                              album="Silence", track=n, duration=30, year=2026,
                              coverArt="cov-1",
                              path=f"/Music/Loopback/Silence/{n}.wav", suffix="wav",
                              **({"starred": "2026-01-01T00:00:00Z"} if str(n) in liked else {}))
                         for n in range(1, 6)]
                response["searchResult3"] = {"song": songs[offset:offset+3]}
            elif method in ("star", "unstar"):
                (liked.add if method == "star" else liked.discard)(args["id"][0])
            else:
                self.send_error(404)
                return
            data = json.dumps({"subsonic-response": response}).encode()
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)


if __name__ == "__main__":
    if sys.argv[1:] == ["--app"]:
        with ThreadingHTTPServer(("127.0.0.1", 0), Handler) as server:
            threading.Thread(target=server.serve_forever, daemon=True).start()
            try:
                sys.exit(subprocess.call(["blood", "run", "--dev", "--", "--mock", str(server.server_port)]))
            except KeyboardInterrupt:
                sys.exit(130)
            finally:
                server.shutdown()
    else:
        ThreadingHTTPServer(("127.0.0.1", 14533), Handler).serve_forever()
