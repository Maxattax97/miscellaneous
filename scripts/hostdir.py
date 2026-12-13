"""Serve a directory over HTTP with rendered Markdown previews."""

import argparse
import io
import shutil
import subprocess
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit

PAGE = """<!doctype html>
<html lang="en">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Markdown preview</title>
<style>
  :root { color-scheme: light dark; }
  body { margin: 2rem auto; padding: 0 1.25rem; max-width: 76ch;
         font: 1rem/1.65 system-ui, sans-serif; overflow-wrap: anywhere; }
  img { max-width: 100%; height: auto; }
  pre, blockquote { background: color-mix(in srgb, CanvasText 7%, Canvas);
                    padding: .75rem 1rem; margin-inline: 0; }
  pre { overflow-x: auto; }
  table { border-collapse: collapse; }
  th, td { border: 1px solid GrayText; padding: .25rem .6rem; }
</style>
<main>
"""


class MarkdownHandler(SimpleHTTPRequestHandler):
    def send_head(self):
        path = Path(self.translate_path(self.path))
        if (
            path.suffix.lower() not in {".md", ".markdown"}
            or urlsplit(self.path).query == "raw"
            or not path.is_file()
        ):
            return super().send_head()

        try:
            with path.open("rb") as source:
                rendered = subprocess.run(
                    [
                        "pandoc",
                        "-f",
                        "markdown-raw_html-markdown_in_html_blocks",
                        "-t",
                        "html5",
                    ],
                    stdin=source,
                    capture_output=True,
                    check=True,
                    timeout=15,
                )
        except OSError:
            self.send_error(500, "Could not open Markdown or start Pandoc")
            return None
        except (subprocess.CalledProcessError, subprocess.TimeoutExpired):
            self.send_error(500, "Could not render Markdown")
            return None

        body = PAGE.encode() + rendered.stdout + b"</main>\n</html>\n"
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header(
            "Content-Security-Policy",
            "script-src 'none'; object-src 'none'; base-uri 'none'",
        )
        self.end_headers()
        return io.BytesIO(body)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("port", type=int, nargs="?", default=8080)
    parser.add_argument("--bind", default="")
    args = parser.parse_args()
    if shutil.which("pandoc") is None:
        parser.error("Pandoc is required to render Markdown. Install pandoc and retry.")

    with ThreadingHTTPServer((args.bind, args.port), MarkdownHandler) as server:
        host, port = server.server_address
        print(f"Serving HTTP on {host}:{port}", flush=True)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass


if __name__ == "__main__":
    main()
