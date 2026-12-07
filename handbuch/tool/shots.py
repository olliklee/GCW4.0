#!/usr/bin/env python3
"""Nimmt die Prototyp-Bilder des Handbuchs auf (nur Standardbibliothek).

Ablauf: Web-Build mit Szenen-Schalter bauen (einmal), dann dieses Skript:

    cd refactoring/arc/prototype/packages/gcw_app
    flutter build web --dart-define=SHOT_SCENES=true
    python ../../../handbuch/tool/shots.py            # alle Motive
    python ../../../handbuch/tool/shots.py tabs-sheet-handy   # nur eines

Das Skript liefert `build/web` selbst aus (mit SPA-Rückfall auf index.html,
damit Deeplinks wie /tool/rotation_rot13 laden), startet Microsoft Edge
headless mit dem DevTools-Protokoll, setzt Fenstergröße (Faktor 2) und
`prefers-color-scheme`, ruft die Adresse mit `shot=<szene>` auf und wartet,
bis die App `SHOT_READY` in die Konsole schreibt (Szenen: gcw_app
`lib/src/shot_scenes.dart`). Ergebnis: `assets/img/proto/<name>.png` und
`<name>.dark.png`. Edge und Server werden am Ende beendet.
"""
from __future__ import annotations

import base64
import functools
import http.server
import json
import os
import shutil
import socket
import struct
import subprocess
import sys
import threading
import time
import urllib.request
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT = HERE.parent / "assets" / "img" / "proto"
WEB = HERE.parents[1] / "prototype" / "packages" / "gcw_app" / "build" / "web"
PROFILE = HERE / ".shots-profile"  # eigenes Edge-Profil, wird gelöscht
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"

PHONE = (412, 860)
WIDE = (1280, 800)
MEDIUM = (900, 800)

# name: (Größe, Pfad mit Query, Szene)
SHOTS: dict[str, tuple[tuple[int, int], str, str]] = {
    "start-liste-aktionsspalte-breit": (WIDE, "/", "start"),
    "start-liste-langdruck-sheet-kompakt": (PHONE, "/", "longpress_sheet"),
    "start-liste-fortsetzen-pille": (PHONE, "/", "resume_pill"),
    "tool-lauf-fortschritt-bestimmt": (PHONE, "/tool/slow_counter?limit=100000000", "run_progress"),
    "tool-lauf-manuell-veraltet": (PHONE, "/tool/slow_counter?limit=5000", "run_stale"),
    "tool-datei-hexdump": (PHONE, "/tool/checker_image", "image_to_hexdump"),
    "tool-bild-aktion-oeffnen": (PHONE, "/tool/checker_image", "image_action"),
    "tool-aktion-oeffnen-in": (PHONE, "/tool/alphabet_values?input=Hello%20World", "open_in"),
    "tool-kind-zurueck": (PHONE, "/tool/alphabet_values?input=Hello%20World", "child_back"),
    "tabs-sheet-handy": (PHONE, "/", "tabs_sheet"),
    "tabs-sheet-tiefe": (MEDIUM, "/", "tabs_depth_wide"),
    "leiste-fuenf-ziele-handy": (PHONE, "/", "tools_destination"),
    "teilen-dialog-qr": (PHONE, "/tool/rotation_rot13?input=Hello%20World", "share_dialog"),
    # Neuaufnahmen alter Motive
    "proto-start-de": (PHONE, "/", "start_de"),
    "proto-start-expanded": (WIDE, "/", "start_wide_two_tabs"),
    "proto-tabs-expanded": (WIDE, "/", "tool_wide_two_rot13"),
    "proto-job-progress": (MEDIUM, "/tool/slow_counter?limit=100000000", "run_progress"),
    "proto-tabs-sheet": (PHONE, "/", "tabs_sheet_rot13"),
    "proto-tab-copy": (PHONE, "/", "tab_copy"),
}


# --- statischer Server mit SPA-Rückfall -------------------------------------
class SpaHandler(http.server.SimpleHTTPRequestHandler):
    def send_head(self):  # noqa: D401 - Standard-Hook
        path = Path(self.translate_path(self.path))
        if not path.exists():
            self.path = "/index.html"
        return super().send_head()

    def log_message(self, *args):  # still
        pass


def free_port() -> int:
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


# --- minimaler WebSocket-Client (RFC 6455, nur Text, Client maskiert) --------
class WebSocket:
    def __init__(self, url: str):
        assert url.startswith("ws://")
        host_port, _, path = url[5:].partition("/")
        host, _, port = host_port.partition(":")
        self.sock = socket.create_connection((host, int(port)), timeout=90)
        key = base64.b64encode(os.urandom(16)).decode()
        self.sock.sendall(
            (f"GET /{path} HTTP/1.1\r\nHost: {host_port}\r\nUpgrade: websocket\r\n"
             f"Connection: Upgrade\r\nSec-WebSocket-Key: {key}\r\n"
             "Sec-WebSocket-Version: 13\r\n\r\n").encode())
        head = b""
        while b"\r\n\r\n" not in head:
            head += self.sock.recv(1)
        if b" 101 " not in head.split(b"\r\n")[0]:
            raise RuntimeError(head.decode(errors="replace"))

    def _read(self, n: int) -> bytes:
        buf = b""
        while len(buf) < n:
            chunk = self.sock.recv(n - len(buf))
            if not chunk:
                raise ConnectionError("WebSocket geschlossen")
            buf += chunk
        return buf

    def send(self, text: str) -> None:
        data = text.encode()
        head = bytearray([0x81])
        n = len(data)
        if n < 126:
            head.append(0x80 | n)
        elif n < 65536:
            head += bytes([0x80 | 126]) + struct.pack(">H", n)
        else:
            head += bytes([0x80 | 127]) + struct.pack(">Q", n)
        mask = os.urandom(4)
        self.sock.sendall(bytes(head) + mask + bytes(b ^ mask[i % 4] for i, b in enumerate(data)))

    def recv(self) -> str:
        parts = []
        while True:
            b1, b2 = self._read(2)
            n = b2 & 0x7F
            if n == 126:
                n = struct.unpack(">H", self._read(2))[0]
            elif n == 127:
                n = struct.unpack(">Q", self._read(8))[0]
            payload = self._read(n)
            op = b1 & 0x0F
            if op == 0x9:  # ping → pong wird von Edge nicht verlangt
                continue
            if op == 0x8:
                raise ConnectionError("WebSocket geschlossen")
            parts.append(payload)
            if b1 & 0x80:
                return b"".join(parts).decode()


class Cdp:
    def __init__(self, ws: WebSocket):
        self.ws, self.next_id, self.events = ws, 0, []

    def call(self, method: str, **params):
        self.next_id += 1
        my = self.next_id
        self.ws.send(json.dumps({"id": my, "method": method, "params": params}))
        while True:
            msg = json.loads(self.ws.recv())
            if msg.get("id") == my:
                if "error" in msg:
                    raise RuntimeError(f"{method}: {msg['error']}")
                return msg.get("result", {})
            self.events.append(msg)

    def wait_console(self, timeout: float) -> str:
        """Wartet auf SHOT_READY oder SHOT_FAIL in der Konsole."""
        end = time.time() + timeout
        self.ws.sock.settimeout(timeout)
        while time.time() < end:
            while self.events:
                msg = self.events.pop(0)
                if msg.get("method") == "Runtime.consoleAPICalled":
                    text = " ".join(str(a.get("value", "")) for a in msg["params"]["args"])
                    if text.startswith(("SHOT_READY", "SHOT_FAIL")):
                        return text
            self.events.append(json.loads(self.ws.recv()))
        return "TIMEOUT"


def capture(cdp: Cdp, base: str, name: str, dark: bool) -> str:
    (w, h), path, scene = SHOTS[name]
    cdp.call("Emulation.setDeviceMetricsOverride", width=w, height=h,
             deviceScaleFactor=2, mobile=False)
    cdp.call("Emulation.setEmulatedMedia", features=[
        {"name": "prefers-color-scheme", "value": "dark" if dark else "light"}])
    # Erst die alte Seite verlassen: Sie speichert sonst entprellt nach dem Löschen.
    cdp.call("Page.navigate", url="about:blank")
    cdp.call("Storage.clearDataForOrigin", origin=base, storageTypes="all")
    cdp.events.clear()
    sep = "&" if "?" in path else "?"
    cdp.call("Page.navigate", url=f"{base}{path}{sep}shot={scene}")
    status = cdp.wait_console(60)
    if status != "SHOT_READY":
        return status
    data = cdp.call("Page.captureScreenshot", format="png")["data"]
    target = OUT / f"{name}{'.dark' if dark else ''}.png"
    target.write_bytes(base64.b64decode(data))
    return f"ok {target.stat().st_size // 1024} KB"


def main(names: list[str]) -> int:
    if not (WEB / "index.html").exists():
        print("build/web fehlt: erst flutter build web --dart-define=SHOT_SCENES=true")
        return 2
    OUT.mkdir(parents=True, exist_ok=True)
    port, dbg = free_port(), free_port()
    httpd = http.server.ThreadingHTTPServer(
        ("127.0.0.1", port), functools.partial(SpaHandler, directory=str(WEB)))
    threading.Thread(target=httpd.serve_forever, daemon=True).start()
    edge = subprocess.Popen([
        EDGE, "--headless=new", f"--remote-debugging-port={dbg}",
        f"--user-data-dir={PROFILE}", "--no-first-run", "--no-default-browser-check",
        "--enable-unsafe-swiftshader", "--hide-scrollbars", "about:blank"],
        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    failures = 0
    try:
        ws_url = None
        for _ in range(100):  # Polling auf den DevTools-Port
            try:
                with urllib.request.urlopen(f"http://127.0.0.1:{dbg}/json/list", timeout=1) as r:
                    pages = [t for t in json.load(r) if t["type"] == "page"]
                if pages:
                    ws_url = pages[0]["webSocketDebuggerUrl"]
                    break
            except OSError:
                pass
            time.sleep(0.1)
        if not ws_url:
            print("DevTools nicht erreichbar")
            return 3
        cdp = Cdp(WebSocket(ws_url))
        cdp.call("Page.enable")
        cdp.call("Runtime.enable")
        base = f"http://127.0.0.1:{port}"
        for name in names:
            for dark in (False, True):
                status = capture(cdp, base, name, dark)
                print(f"{name}{' dark' if dark else ''}: {status}")
                failures += not status.startswith("ok")
        try:
            cdp.call("Browser.close")
        except (OSError, ConnectionError, RuntimeError):
            pass
    finally:
        try:
            edge.wait(timeout=10)
        except subprocess.TimeoutExpired:
            edge.kill()
        httpd.shutdown()
        shutil.rmtree(PROFILE, ignore_errors=True)
    return 1 if failures else 0


if __name__ == "__main__":
    wanted = sys.argv[1:] or list(SHOTS)
    unknown = [n for n in wanted if n not in SHOTS]
    if unknown:
        sys.exit(f"unbekannt: {unknown}")
    sys.exit(main(wanted))
