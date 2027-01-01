"""Measures how fast the exported browser version runs: opens a save in Chrome, plays it, and prints the SPEED part of a report.

Use: python3 tests/web_speed.py SITE SAVE OUT [SPEED] [SECONDS] [SCALE]
SITE is the folder holding the exported index.html, SAVE a .godseed file, such as tests/saves/milestone_6.godseed, which has 80 people
and a house-sized god. OUT receives the report and a picture. SPEED is the key for the game's speed: 1, 2, 3, or 0 to stay paused.
Without a real graphics card most of the time goes to drawing pixels, so SCALE can shrink the window: at 0.2 what is left is mostly the game's own work.
Needs the `playwright` package and an installed Chrome.
"""
import base64
import functools
import http.server
import pathlib
import sys
import threading
import zipfile

from playwright.sync_api import sync_playwright

# SITE: folder of the exported game. SAVE: the save to play. OUT: folder for the results.
SITE, SAVE, OUT = (pathlib.Path(part) for part in sys.argv[1:4])
# SPEED: key that sets the game's speed. SECONDS: how long to play. SCALE: size of the window, as a share of 1600 by 900.
SPEED, SECONDS, SCALE = (sys.argv[4:] + ["3", "40", "1"][len(sys.argv) - 4:])[:3]
SECONDS, SCALE = int(SECONDS), float(SCALE)
# BUTTON: middle of the "Save report" button. Unit: pixels.
BUTTON = (569 * SCALE, 587 * SCALE)
# FOLDER: the game's folder among the browser's files.
FOLDER = "/userfs/Godseed"
# PUT: puts a save, given as [folder, text in base 64], where the game looks for its autosave.
PUT = """async ([folder, data]) => {
  const db = await new Promise(done => { const ask = indexedDB.open('/userfs'); ask.onsuccess = () => done(ask.result); });
  const work = db.transaction('FILE_DATA', 'readwrite'), files = work.objectStore('FILE_DATA');
  for (const path of [folder, folder + '/saves']) files.put({timestamp: new Date(), mode: 0o40777}, path);
  files.put({timestamp: new Date(), mode: 0o100666, contents: Uint8Array.from(atob(data), c => c.charCodeAt(0))}, folder + '/saves/Autosave.godseed');
  await new Promise(done => work.oncomplete = done);
  db.close(); }"""


def open_game(page):
    """Opens the game in `page` and waits until its loading screen is gone."""
    page.goto(address + "index.html")
    page.wait_for_function("!document.getElementById('status') || getComputedStyle(document.getElementById('status')).visibility === 'hidden'", timeout=120000)
    page.wait_for_timeout(5000)


OUT.mkdir(parents=True, exist_ok=True)
# handler: serves SITE without logging each file. server: the local web server, on a free port. address: where it is.
handler = type("Quiet", (http.server.SimpleHTTPRequestHandler,), {"log_message": lambda *_: None})
server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(handler, directory=str(SITE)))
threading.Thread(target=server.serve_forever, daemon=True).start()
address = f"http://127.0.0.1:{server.server_port}/"

with sync_playwright() as play:
    browser = play.chromium.launch(channel="chrome", args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader"])
    page = browser.new_page(viewport={"width": int(1600 * SCALE), "height": int(900 * SCALE)}, accept_downloads=True)
    open_game(page)  # makes the browser's folder for the game
    page.goto(address + "index.icon.png")  # leave it, so that it can't write over the save
    page.evaluate(PUT, [FOLDER, base64.b64encode(SAVE.read_bytes()).decode()])
    open_game(page)
    page.keyboard.press("Enter")  # Continue
    page.wait_for_timeout(1000)
    if SPEED != "0":
        page.keyboard.press(SPEED)
    page.wait_for_timeout(SECONDS * 1000)
    if SPEED != "0":
        page.keyboard.press("Space")
    page.screenshot(path=OUT / "speed.png")
    page.keyboard.press("F2")
    page.wait_for_timeout(1500)
    page.keyboard.type("speed", delay=80)
    with page.expect_download(timeout=60000) as waiting:  # waiting: the download the button starts
        page.mouse.click(*BUTTON)
    waiting.value.save_as(OUT / "speed.zip")
    browser.close()

with zipfile.ZipFile(OUT / "speed.zip") as files:  # files: the report's contents
    text = files.read("report.txt").decode()  # the readable part
print(text[:text.index("TUNING CHANGES")])
