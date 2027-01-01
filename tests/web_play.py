"""Plays the exported browser version in Chrome: starts a game, builds up a day, reports, reloads, and reports again.

Use: python3 tests/web_play.py SITE OUT
SITE is the folder holding the exported index.html. OUT receives the two report zips and pictures.
Needs the `playwright` package and an installed Chrome.
"""
import functools
import http.server
import pathlib
import re
import sys
import threading
import time
import zipfile

from playwright.sync_api import sync_playwright

# SITE: folder of the exported game. OUT: folder for the results.
SITE, OUT = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
# SAVE: middle of the "Save report" button in a 1600 by 900 window, which is not the design size, so the picture is stretched. Unit: pixels.
SAVE = (569, 587)
# DAY_WAIT: longest wait for one game day at 6x speed on a slow computer. Unit: seconds.
DAY_WAIT = 240
# SAVE_WAIT: longest wait for the browser to store the autosave. A player who leaves sooner than it takes loses that day. Unit: seconds.
SAVE_WAIT = 60
# EAR: put into the page before the game starts. It measures what the game sends to the speakers, and keeps frames longer than a fifth of a second as [when, how long] in ms.
EAR = """(() => { const join = AudioNode.prototype.connect; window.taps = []; window.slow = [];
AudioNode.prototype.connect = function (to, ...rest) { if (to instanceof AudioDestinationNode && !this.tapped) { this.tapped = true;
    const tap = this.context.createAnalyser(); tap.fftSize = 8192; join.call(this, tap); taps.push(tap); } return join.call(this, to, ...rest); };
let last = performance.now(); (function frame() { const now = performance.now(); if (now - last > 200) slow.push([Math.round(now), Math.round(now - last)]); last = now; requestAnimationFrame(frame); })(); })()"""
# LOUD: how loud that is at this moment. Unit: share of the loudest possible.
LOUD = """() => Math.max(0, ...taps.map(tap => { const wave = new Float32Array(tap.fftSize); tap.getFloatTimeDomainData(wave); return Math.sqrt(wave.reduce((sum, x) => sum + x * x, 0) / wave.length); }))"""


def listen(page, seconds):
    """Returns how loud the game in `page` is, measured twice a second for `seconds`."""
    out = []  # the measurements
    for _ in range(seconds * 2):
        out.append(round(page.evaluate(LOUD), 4))
        page.wait_for_timeout(500)
    return out


def report(page, name, note):
    """Saves a report through the game's own window, keeps the zip as `name`, and returns the text of report.txt."""
    page.keyboard.press("F2")
    page.wait_for_timeout(1500)
    page.keyboard.type(note, delay=60)
    page.screenshot(path=OUT / f"{name}-window.png")
    with page.expect_download(timeout=60000) as waiting:  # waiting: the download the button starts
        page.mouse.click(*SAVE)
    target = OUT / f"{name}.zip"  # where the zip is kept
    waiting.value.save_as(target)
    page.screenshot(path=OUT / f"{name}.png")
    with zipfile.ZipFile(target) as files:  # files: the report's contents
        text = files.read("report.txt").decode()  # the readable part
        picture = files.read("screen.png")  # the game's own picture
    assert note in text, "the typed note is missing from the report"
    assert len(picture) > 50000, f"the picture is nearly empty ({len(picture)} bytes)"
    return text


def tick(text):
    """Returns the game tick written in report text `text`."""
    return int(re.search(r"tick (\d+)", text).group(1))


def open_game(page, address):
    """Opens the game at `address` in `page` and waits until its loading screen is gone."""
    page.goto(address)
    page.wait_for_function("!document.getElementById('status') || getComputedStyle(document.getElementById('status')).visibility === 'hidden'", timeout=120000)
    page.wait_for_timeout(5000)


OUT.mkdir(parents=True, exist_ok=True)
# handler: serves SITE without logging each file. server: the local web server, on a free port.
handler = type("Quiet", (http.server.SimpleHTTPRequestHandler,), {"log_message": lambda *_: None})
server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(handler, directory=str(SITE)))
threading.Thread(target=server.serve_forever, daemon=True).start()
address = f"http://127.0.0.1:{server.server_port}/index.html"  # where the game is
problems = []  # errors the page or the engine printed

with sync_playwright() as play:
    browser = play.chromium.launch(channel="chrome", args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader"])
    page = browser.new_page(viewport={"width": 1600, "height": 900}, accept_downloads=True)
    page.add_init_script(EAR)
    page.on("pageerror", lambda error: problems.append(f"page: {error}"))
    page.on("console", lambda line: problems.append(line.text) if line.type == "error" else print("console:", line.text))

    began = time.time()  # when loading began
    open_game(page, address)
    print(f"loaded in {time.time() - began - 5:.1f} s")
    page.screenshot(path=OUT / "title.png")
    for _ in range(3):  # New game, then the note on what it contains, then Begin
        page.keyboard.press("Enter")
        page.wait_for_timeout(1500)
    first = report(page, "first", "before play")  # report on the untouched game
    assert tick(first) == 0, "the game did not start paused"

    page.keyboard.press("3")
    heard = listen(page, 15)  # sound while it plays
    page.keyboard.press("n")
    page.wait_for_timeout(1500)
    off = listen(page, 3)  # and with sound turned off
    page.keyboard.press("n")
    print(f"::notice::sound: playing {heard}, off {off}, slow frames {page.evaluate('slow')[:40]}")
    assert max(heard) > 0.002, "the game is silent"
    assert max(off) < 0.0005, "N doesn't turn sound off"
    began = time.time()
    while True:  # play until the first morning's autosave has surely been made
        page.wait_for_timeout(20000)
        page.keyboard.press("Space")
        played = report(page, "played", "after play")  # report on the game so far
        speed = tick(played) / (time.time() - began)  # how fast it ran. Unit: ticks per second
        print(f"tick {tick(played)}, {speed:.0f} ticks a second, {re.search(r'seed.*', played).group(0)}")
        if not re.search(r"day 1,", played.splitlines()[1]):
            break
        assert time.time() - began < DAY_WAIT, "a day never passed"
        page.keyboard.press("Space")

    until = time.time() + SAVE_WAIT  # when to give up on the autosave
    while True:  # slow frames delay the browser's writes, so wait for the autosave itself
        kept = page.evaluate("""async () => { const out = []; for (const base of await indexedDB.databases()) {
        const db = await new Promise(done => { const ask = indexedDB.open(base.name); ask.onsuccess = () => done(ask.result); });
        for (const store of db.objectStoreNames) out.push(...await new Promise(done => { const ask = db.transaction(store).objectStore(store).getAllKeys(); ask.onsuccess = () => done(ask.result); }));
        db.close(); } return out; }""")  # files the browser has kept, to tell a failed save from a failed load
        if any("Autosave" in str(key) for key in kept) or time.time() > until:
            break
        page.wait_for_timeout(1000)
    print(f"the autosave was waited for {time.time() - until + SAVE_WAIT:.0f} s")
    print("kept in the browser:", [key for key in kept if "saves" in str(key)])
    open_game(page, address)
    page.keyboard.press("Enter")  # Continue
    page.wait_for_timeout(1500)
    again = report(page, "again", "after reload")  # report on the game that comes back
    seeds = [re.search(r"seed (\d+)", text).group(1) for text in (played, again)]  # world before and after
    print(f"after reloading: tick {tick(again)}, seeds {seeds}")
    print("errors so far:", problems)
    assert seeds[0] == seeds[1] and tick(again) > 0, "the autosave did not survive a reload"
    browser.close()

print("\n".join(problems))
assert not problems, "the game printed errors"
print("The browser version works.")
