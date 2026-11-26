"""Launch the local HTML design preview. Live accounts and APIs use Flutter/Supabase."""
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit

class Preview(SimpleHTTPRequestHandler):
    def do_GET(self):
        path = urlsplit(self.path).path
        if path not in {"/", "/index.html", "/app.js", "/styles.css", "/logo_showcase.html"} and not path.startswith(("/assets/", "/svg_screens/")):
            self.send_error(404)
            return
        root = Path(__file__).resolve().parent
        resolved = Path(self.translate_path(path)).resolve()
        if resolved != root and not any(resolved == root / f for f in ("index.html","app.js","styles.css","logo_showcase.html")) and not any(resolved.is_relative_to(root / sub) for sub in ("assets","svg_screens")):
            self.send_error(404)
            return
        super().do_GET()

    do_HEAD = do_GET

if __name__ == "__main__":
    from functools import partial
    handler = partial(Preview, directory=str(Path(__file__).resolve().parent))
    ThreadingHTTPServer(("127.0.0.1", 8000), handler).serve_forever()
