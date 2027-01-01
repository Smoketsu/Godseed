"""Makes every sound and piece of music in Godseed from formulas and writes them to sound/*.ogg. Nothing is recorded or copied from anywhere.

Run it from the project folder:  python3 tools/make_sound.py [NAME ...]   (needs the numpy package and the ffmpeg program)
With names, only those are made again. data/sounds.json says when each is played; view/sound.gd plays them.
To replace one by a recording, put a file of the same name in sound/, take its entry out of SOUNDS or TUNES below, and add it to docs/CREDITS.md.
"""
import subprocess
import sys
import zlib
from pathlib import Path

import numpy as np

# Project folder.
ROOT = Path(__file__).resolve().parent.parent
# Samples per second. Unit: hertz.
RATE = 24000
# Random numbers; started afresh for each sound, so each is the same every time whatever else is made.
RNG = np.random.default_rng(7)


def clock(seconds):
    """Returns the time of every sample of a sound that lasts `seconds`. Unit: seconds."""
    return np.arange(round(seconds * RATE)) / RATE


def fade(t, rise, fall):
    """Returns a loudness curve over the times `t`: up in `rise` seconds, then dying away to about a third every `fall` seconds."""
    return np.minimum(1.0, t / rise) * np.exp(-t / fall)


def hump(t):
    """Returns a loudness curve over the times `t` that swells from nothing and back to nothing."""
    return np.sin(np.pi * t / t[-1]) ** 2


def noise(seconds, low, high):
    """Returns `seconds` of noise holding only tones from `low` to `high` hertz, its ends fitting together so that it can go round."""
    size = round(seconds * RATE)  # samples
    tones = np.fft.rfft(RNG.standard_normal(size))  # every tone in it
    at = np.fft.rfftfreq(size, 1 / RATE)  # the pitch of each
    tones *= 1 / (1 + (low / np.maximum(at, 1)) ** 4) / (1 + (at / high) ** 4)
    return loud(np.fft.irfft(tones, size))


def loud(wave, peak=1.0):
    """Returns `wave` scaled so that its loudest sample is `peak`."""
    return wave * peak / max(1e-9, np.abs(wave).max())


def glide(pitch):
    """Returns how far a tone has turned at each sample when `pitch` lists its hertz at each sample. Unit: radians."""
    return 2 * np.pi * np.cumsum(pitch) / RATE


def curve(t, *points):
    """Returns values over the times `t` that pass through `points` at equal distances."""
    return np.interp(t, np.linspace(0, t[-1], len(points)), points)


def voice(pitch, mouth, rough=0.0):
    """Returns a throat's sound. `pitch` lists its hertz at each sample, `mouth` has (hertz, width, strength) of each tone the mouth brings out,
    and `rough` from 0 to 1 is how much it rasps."""
    turn = glide(pitch * (1 + rough * 0.06 * noise(len(pitch) / RATE, 20, 90)))  # the throat's own turning
    out = np.zeros(len(pitch))  # the sum
    for n in range(1, 40):
        tone = pitch * n  # this overtone at each sample
        if tone.min() > RATE * 0.45:
            break
        strength = sum(s * np.exp(-((tone - at) / width) ** 2) for at, width, s in mouth) + 0.02  # how much of it gets out
        out += strength * np.sin(turn * n) / n ** 0.5 * (tone < RATE * 0.45)
    return loud(out * (1 + rough * noise(len(pitch) / RATE, 25, 70)))


def pluck(hertz, seconds=2.5, bright=1.0):
    """Returns a plucked gut string of `hertz` that rings for `seconds`. `bright` is how many of its overtones are heard."""
    t = clock(seconds)
    out = np.zeros(len(t))  # the sum
    for n in range(1, 14):
        if hertz * n > RATE * 0.45:
            break
        out += np.sin(np.pi * n * 0.21) / n * bright ** (n - 1) * np.sin(2 * np.pi * hertz * n * (1 + 0.00012 * n * n) * t) * np.exp(-t * (1.1 + 0.28 * n * n * (hertz / 220) ** 0.5))
    out += 0.05 * np.exp(-t * 90) * noise(seconds, 300, 2500)
    return out * np.minimum(1, t / 0.003) * np.minimum(1, (seconds - t) / 0.2)


def bell(hertz, seconds, parts=((1, 1), (2.01, 0.5), (2.76, 0.35), (4.07, 0.18), (5.4, 0.1))):
    """Returns a struck bell of `hertz` that rings for `seconds`. `parts` has (multiple of its pitch, strength) of each tone in it."""
    t = clock(seconds)
    return loud(sum(s * np.sin(2 * np.pi * hertz * m * t) * np.exp(-t * (3.5 / seconds) * m ** 0.7) for m, s in parts) * np.minimum(1, t / 0.002) * np.minimum(1, (seconds - t) / 0.1))


def knock(hertz, fall, wood=0.5):
    """Returns something solid being struck: a body of `hertz` that rings for `fall` seconds, with `wood` of noise from the blow."""
    t = clock(fall * 6 + 0.02)
    ring = np.sin(glide(hertz * (1 + 0.5 * np.exp(-t * 80)))) + 0.4 * np.sin(2 * np.pi * hertz * 2.7 * t) * np.exp(-t / fall)  # the body
    return loud(fade(t, 0.001, fall) * ring + wood * fade(t, 0.0005, 0.012) * noise(len(t) / RATE, 500, 6000))


def put(out, at, part, strength=1.0):
    """Adds `part` to `out`, starting `at` seconds in, `strength` times as loud. What doesn't fit is cut off. Returns `out`."""
    begin = int(at * RATE)  # its first sample
    part = part[:max(0, len(out) - begin)]
    out[begin:begin + len(part)] += part * strength
    return out


def mix(seconds, *parts):
    """Returns `seconds` of sound made of `parts`, each (start in seconds, sound, strength)."""
    out = np.zeros(round(seconds * RATE))  # the sum
    for at, part, strength in parts:
        put(out, at, part, strength)
    return out


def room(wave, seconds=1.2, wet=0.25):
    """Returns `wave` as heard in a stone hall that echoes for `seconds`; `wet` is how much of the echo is heard."""
    t = clock(seconds)
    echo = noise(seconds, 150, 3500) * np.exp(-t * 5 / seconds)  # what one clap would leave
    size = len(wave) + len(echo)  # samples, with the tail
    tail = np.fft.irfft(np.fft.rfft(wave, size) * np.fft.rfft(echo, size), size)  # the echo of it all
    return np.pad(wave, (0, len(echo))) + loud(tail, np.abs(wave).max()) * wet


def grains(seconds, count, low, high, fall, even=False):
    """Returns `seconds` with `count` tiny bursts of noise between `low` and `high` hertz, each dying in `fall` seconds; equally far apart if `even`."""
    out = np.zeros(round(seconds * RATE))  # the sum
    for k in range(count):
        burst = noise(fall * 6, low, high) * fade(clock(fall * 6), 0.0005, fall)  # one of them
        put(out, (k / count if even else RNG.random()) * (seconds - fall * 6), burst, RNG.uniform(0.2, 1.0))
    return out


def whistle(*notes):
    """Returns a bird's call from `notes`: (start, length, hertz at the start, hertz at the end) of each."""
    out = np.zeros(int((max(n[0] + n[1] for n in notes) + 0.05) * RATE))  # the sum
    for at, length, a, b in notes:
        t = clock(length)
        put(out, at, np.sin(glide(curve(t, a, b))) * hump(t))
    return out


# ---- the sounds ----
# What each function makes is its name. They are in data/sounds.json with the moment each is for.
def chop():
    return mix(0.35, (0, knock(190, 0.03, 0.9), 1), (0.01, grains(0.2, 9, 900, 5000, 0.006), 0.4))

def mine():
    return mix(0.5, (0, bell(1900, 0.35, ((1, 1), (1.52, 0.7), (2.34, 0.5), (3.1, 0.3))), 0.45), (0, knock(140, 0.02, 1), 0.8), (0.06, grains(0.35, 14, 600, 4000, 0.008), 0.35))

def hammer():
    return mix(0.3, (0, knock(330, 0.022, 0.6), 1), (0, bell(2400, 0.12), 0.12))

def dig():
    t = clock(0.3)
    return noise(0.3, 200, 1800) * fade(t, 0.04, 0.07) + 0.5 * grains(0.3, 20, 800, 3500, 0.005)

def rustle():
    t = clock(0.4)
    return noise(0.4, 1800, 7000) * hump(t) * (0.5 + 0.5 * np.abs(np.sin(2 * np.pi * 9 * t)))

def sweep():
    t = clock(0.45)
    return noise(0.45, 900, 4500) * hump(t) ** 0.7

def sizzle():
    t = clock(1.4)
    return (noise(1.4, 2500, 9000) * 0.25 + grains(1.4, 60, 1500, 8000, 0.004)) * np.minimum(1, np.minimum(t / 0.2, (1.4 - t) / 0.4))

def drop():
    return knock(120, 0.03, 0.5)

def swing():
    t = clock(0.28)
    return noise(0.28, 500, 2600) * hump(t) ** 2

def hit():
    return mix(0.3, (0, knock(85, 0.05, 0.8), 1), (0, swing()[:4000], 0.35))

def arrow():
    t = clock(0.35)
    return mix(0.4, (0, pluck(150, 0.3, 0.9), 1.2), (0.03, noise(0.35, 1800, 5000) * fade(t, 0.02, 0.09), 0.5))

def crash():
    return mix(1.0, (0, knock(70, 0.09, 1), 1), (0.05, knock(160, 0.04, 1), 0.7), (0.17, knock(230, 0.03, 1), 0.5), (0.05, grains(0.9, 40, 300, 3500, 0.012), 0.5))

def horn():
    t = clock(1.9)
    pitch = curve(t, 138, 147, 147, 147, 147, 140)  # an animal's horn, a little flat at both ends
    return room(voice(pitch, ((420, 260, 1), (900, 300, 0.5)), 0.15) * np.minimum(1, np.minimum(t / 0.15, (1.9 - t) / 0.5)))

def wolf():
    t = clock(2.6)
    return room(voice(curve(t, 300, 440, 560, 550, 540, 500, 380), ((560, 260, 1), (1150, 300, 0.25))) * hump(t) ** 0.6, 2.0, 0.5)

def toll():
    return room(bell(147, 4.0), 2.0, 0.35)

def chime():
    return room(mix(2.0, (0, bell(587, 1.6), 0.7), (0.13, bell(880, 1.8), 0.6)), 1.2, 0.3)

def joy():
    return room(mix(2.6, *[(k * 0.13, pluck(h, 2.0), 0.8) for k, h in enumerate((294, 370, 440, 587, 740))]), 1.5, 0.35)

def turn():
    return room(mix(3.2, *[(k * 0.22, pluck(h, 2.6), 0.8) for k, h in enumerate((147, 220, 294, 330))]), 1.8, 0.4)

def dread():
    t = clock(3.5)
    return room((np.sin(glide(curve(t, 124, 116, 110))) + 0.6 * np.sin(glide(curve(t, 175, 172, 164))) + 0.5 * np.sin(glide(curve(t, 62, 58, 55))) + 0.35 * noise(3.5, 100, 600)) * hump(t), 2.0, 0.4)

def knocks():
    return room(mix(0.9, *[(k * 0.2, knock(210, 0.035, 0.5), 1) for k in range(3)]), 0.8, 0.2)

def shimmer():
    t = clock(2.6)
    return room(sum(np.sin(2 * np.pi * h * t + 3 * np.sin(2 * np.pi * (0.7 + 0.2 * k) * t)) * np.roll(hump(t), int(k * 0.12 * RATE)) for k, h in enumerate((587, 740, 880, 1175, 1480))), 2.0, 0.5)

def coins():
    return mix(0.7, *[(0.05 + 0.09 * k, bell(h, 0.3, ((1, 1), (1.47, 0.6), (2.09, 0.4))), 0.6) for k, h in enumerate((2300, 2750, 2100, 2900))])

def crack():
    return mix(1.1, (0, grains(0.5, 16, 1200, 7000, 0.006), 0.8), (0.3, knock(420, 0.02, 1), 1), (0.36, grains(0.6, 22, 900, 6000, 0.01), 0.7))

def heart():
    return mix(1.0, (0, knock(78, 0.05, 0.05), 1), (0.24, knock(66, 0.06, 0.05), 0.7))

def click():
    return mix(0.06, (0, knock(900, 0.006, 0.3), 1))

def alert():
    return room(mix(0.9, (0, pluck(440, 0.8), 1), (0.12, pluck(349, 0.8), 1)), 0.8, 0.2)

def bird_a():
    return whistle((0, 0.09, 3200, 3900), (0.14, 0.09, 3200, 3900), (0.3, 0.2, 4100, 3000))

def bird_b():
    return whistle((0, 0.25, 2500, 2450), (0.33, 0.35, 2100, 2050))

def owl():
    t = clock(0.5)
    hoot = np.sin(glide(curve(t, 340, 370, 350))) * hump(t)  # one of them
    return room(mix(1.6, (0, hoot[:5000], 0.6), (0.45, hoot, 1)), 1.5, 0.4)

def hum():
    out = np.zeros(int(4.2 * RATE))  # someone humming a line by themselves
    for at, length, hertz in ((0, 0.9, 196), (0.85, 0.6, 220), (1.4, 1.0, 262), (2.35, 0.6, 247), (2.9, 1.2, 196)):
        t = clock(length)
        put(out, at, voice(hertz * (1 + 0.008 * np.sin(2 * np.pi * 5 * t)), ((260, 160, 1), (700, 200, 0.12))) * hump(t) ** 0.5)
    return room(out, 1.0, 0.25)

# The canine's voice. The game plays each lower the larger it has grown.
DOG = ((620, 260, 1), (1250, 320, 0.7), (2500, 500, 0.25))

def canine_bark():
    t = clock(0.22)
    one = voice(curve(t, 380, 520, 330), DOG, 0.5) * fade(t, 0.01, 0.07)  # one of them
    return room(mix(0.6, (0, one, 1), (0.28, one, 0.8)), 0.6, 0.15)

def canine_whine():
    t = clock(0.9)
    return voice(curve(t, 620, 780, 700, 820, 600), ((800, 260, 1), (1600, 300, 0.3))) * hump(t)

def canine_growl():
    t = clock(1.4)
    return voice(curve(t, 92, 105, 88), ((400, 200, 1), (900, 300, 0.5)), 1.0) * hump(t) ** 0.6

def canine_howl():
    t = clock(2.4)
    return room(voice(curve(t, 330, 480, 620, 610, 600, 430), DOG) * hump(t) ** 0.6, 2.2, 0.5)

def canine_yelp():
    t = clock(0.3)
    return voice(curve(t, 700, 1150, 620), DOG, 0.1) * hump(t)

def canine_pant():
    t = clock(1.2)
    return noise(1.2, 500, 2600) * np.sin(2 * np.pi * 2.5 * t) ** 2 * hump(t) ** 0.3

# The slime's: bubbles in something thick.
def bubble(a, b, length):
    """Returns one bubble that goes from `a` to `b` hertz in `length` seconds."""
    t = clock(length)
    return np.sin(glide(curve(t, a, b))) * hump(t)

def slime_calm():
    return mix(0.9, (0, bubble(110, 210, 0.3), 1), (0.35, bubble(90, 260, 0.35), 0.8))

def slime_play():
    return mix(0.9, *[(k * 0.13, bubble(150 + 40 * k, 420 + 60 * k, 0.16), 0.9) for k in range(5)])

def slime_sad():
    t = clock(1.5)
    return np.sin(glide(curve(t, 260, 210, 120) * (1 + 0.05 * np.sin(2 * np.pi * 6 * t)))) * hump(t)

def slime_angry():
    t = clock(1.4)
    return mix(1.5, (0, voice(curve(t, 60, 72, 55), ((180, 120, 1), (420, 150, 0.5)), 0.8) * hump(t), 1), *[(0.1 + k * 0.17, bubble(70, 190, 0.2), 0.6) for k in range(7)])

# The serpent's: breath over scales.
def serpent_calm():
    t = clock(1.6)
    return noise(1.6, 300, 1500) * hump(t) ** 2

def serpent_play():
    t = clock(0.9)
    return noise(0.9, 2500, 8000) * hump(t) * (np.sin(2 * np.pi * 7 * t) > 0) * 0.8

def serpent_sad():
    t = clock(1.6)
    return 0.6 * noise(1.6, 1500, 5000) * hump(t) + 0.5 * np.sin(glide(curve(t, 190, 170, 130))) * hump(t)

def serpent_angry():
    t = clock(1.5)
    return noise(1.5, 2500, 9500) * np.minimum(1, t / 0.15) * np.minimum(1, (1.5 - t) / 0.5) + 0.6 * grains(1.5, 45, 1200, 5000, 0.007, True)

# Loops. Their ends fit together.
def swell(seconds, low, high, *turns):
    """Returns a curve of `seconds` between `low` and `high` that comes back to where it began. `turns` are how often it rises in that time."""
    t = clock(seconds)
    wave = sum(np.sin(2 * np.pi * n * t / seconds + n) for n in turns) / len(turns)  # from -1 to 1
    return low + (high - low) * (wave + 1) / 2

def wind():
    return noise(12, 120, 500) * swell(12, 0.3, 1, 1, 3) + 0.25 * noise(12, 500, 1400) * swell(12, 0, 1, 2, 5)

def storm():
    return noise(12, 150, 900) * swell(12, 0.5, 1, 2, 5) + 0.5 * noise(12, 700, 1100) * swell(12, 0, 1, 1, 4) ** 2

def rain():
    return 0.6 * noise(8, 1500, 8000) + 0.5 * grains(8, 500, 1500, 7000, 0.004)

def fire():
    return 0.25 * noise(8, 80, 500) * swell(8, 0.6, 1, 3, 7) + grains(8, 70, 900, 6000, 0.005)

def crickets():
    t = clock(8)
    return sum(np.sin(2 * np.pi * h * t) * np.clip(3 * np.sin(2 * np.pi * 24 * t), 0, 1) * np.clip(9 * (np.sin(2 * np.pi * n * t / 8 + n) - 0.2), 0, 1) * s for h, n, s in ((4200, 9, 1), (4650, 7, 0.6), (3900, 11, 0.4)))


# ---- the music ----
def hertz(name):
    """Returns the pitch of the note called `name`, such as "D4" or "F#3". Unit: hertz."""
    return 440 * 2 ** (("C C#D D#E F F#G G#A A#B ".index((name[:-1] + " ")[:2]) // 2 - 9) / 12 + int(name[-1]) - 4)


def tune(chords, melody, beat, thin):
    """Returns a piece. `chords` lists the notes of each bar, lowest first. `melody` has a (note or "-", beats) for each note. A beat lasts `beat` seconds.
    If `thin`, only the melody is left, slower and an octave lower where it is high, with the lowest note of every other bar under it."""
    bars = len(chords)  # how long it is
    each = sum(length for _, length in melody) / bars  # beats in a bar
    beat = beat * (1.25 if thin else 1)
    out = np.zeros(int((bars * each * beat + 4) * RATE))  # the sum
    for k, chord in enumerate(chords):
        at = k * each * beat  # when the bar begins
        if thin:
            if k % 2 == 0:
                put(out, at, pluck(hertz(chord[0]), 4, 0.6), 0.5)
            continue
        put(out, at, pluck(hertz(chord[0]), 3.5, 0.8), 0.7)
        for step in range(1, int(each * 2)):  # the chord, broken up
            put(out, at + step * beat / 2 + RNG.uniform(0, 0.02), pluck(hertz(chord[1 + (step * 2 - step // 3) % (len(chord) - 1)]), 2.0, 0.7), RNG.uniform(0.2, 0.32))
        t = clock(each * beat * 1.1)
        put(out, at, sum(np.sin(2 * np.pi * hertz(n) * t + np.sin(2 * np.pi * 4.5 * t) * 0.15) for n in chord[1:3]) * hump(t), 0.05)  # a soft breath under it
    at = 0.0  # when the next note begins
    for name, length in melody:
        if name != "-":
            put(out, at + RNG.uniform(0, 0.025), pluck(hertz(name) / (2 if thin and hertz(name) > 500 else 1), min(4.0, length * beat + 1.5), 0.95), 0.6 if thin else 0.75)
        at += length * beat
    return room(out, 2.4, 0.45 if thin else 0.3)


# The pieces, name -> [chords, melody, seconds in a beat]. "road" has three beats in a bar, the others four.
TUNES = {
    "ember": [[c.split() for c in ("D2 A3 D4 F4", "C3 G3 C4 E4", "G2 B3 D4 G4", "D2 A3 D4 F4", "D2 A3 D4 F4", "C3 G3 E4 G4", "A2 E3 A3 C4", "D2 A3 D4 F4",
                                   "F2 A3 C4 F4", "C3 G3 C4 E4", "G2 B3 D4 G4", "A2 E3 A3 C4", "D2 A3 D4 F4", "C3 G3 C4 E4", "G2 B3 D4 G4", "D2 A3 D4 A4")],
              [("A4", 2), ("F4", 1), ("E4", 1), ("G4", 3), ("E4", 1), ("D4", 2), ("B3", 1), ("D4", 1), ("A3", 4), ("A4", 2), ("D5", 1), ("C5", 1), ("G4", 3), ("E4", 1), ("A4", 1), ("G4", 1), ("E4", 2), ("D4", 4),
               ("C5", 2), ("A4", 2), ("G4", 1), ("A4", 1), ("E4", 2), ("D4", 1), ("E4", 1), ("G4", 2), ("A4", 4), ("F4", 2), ("E4", 1), ("D4", 1), ("E4", 2), ("C4", 2), ("B3", 2), ("C4", 2), ("D4", 4)], 0.82],
    "road": [[c.split() for c in ("G2 D3 G3 B3", "E2 B3 E4 G4", "C3 G3 C4 E4", "D2 A3 D4 F#4", "G2 D3 G3 B3", "E2 B3 E4 G4", "A2 E3 C4 E4", "D2 A3 D4 F#4",
                                  "C3 G3 C4 E4", "G2 D3 G3 B3", "A2 E3 C4 E4", "E2 B3 E4 G4", "C3 G3 C4 E4", "D2 A3 D4 F#4", "G2 D3 G3 B3", "G2 D3 G3 D4")],
             [("D4", 1), ("G4", 1), ("A4", 1), ("B4", 3), ("G4", 3), ("F#4", 2), ("D4", 1), ("B4", 3), ("B4", 1), ("A4", 1), ("G4", 1), ("E4", 3), ("A4", 2), ("F#4", 1),
              ("G4", 3), ("D5", 2), ("B4", 1), ("C5", 3), ("B4", 1), ("A4", 1), ("G4", 1), ("E4", 3), ("F#4", 1), ("A4", 1), ("D5", 1), ("B4", 2), ("A4", 1), ("G4", 3)], 0.72],
    "shell": [[c.split() for c in ("A2 E3 A3 C4", "F2 C4 F4 A4", "C3 G3 C4 E4", "G2 B3 D4 G4", "A2 E3 A3 C4", "D2 A3 D4 F4", "E2 B3 E4 G4", "A2 E3 A3 E4",
                                   "F2 C4 F4 A4", "G2 B3 D4 G4", "A2 E3 A3 C4", "D2 A3 D4 F4", "F2 C4 F4 A4", "E2 B3 E4 G4", "A2 E3 A3 E4")],
              [("E4", 3), ("C4", 1), ("A3", 4), ("G4", 2), ("E4", 2), ("D4", 4), ("E4", 2), ("A4", 2), ("F4", 2), ("D4", 2), ("B3", 2), ("D4", 2), ("C4", 2), ("A3", 2),
               ("A4", 2), ("C5", 2), ("B4", 2), ("G4", 2), ("A4", 2), ("E4", 2), ("F4", 2), ("D4", 2), ("C4", 2), ("D4", 2), ("B3", 2), ("E4", 2), ("A3", 4)], 0.88],
}
# The single sounds, each made by the function of its name.
SOUNDS = [chop, mine, hammer, dig, rustle, sweep, sizzle, drop, swing, hit, arrow, crash, horn, wolf, toll, chime, joy, turn, dread, knocks, shimmer, coins, crack, heart, click, alert, bird_a, bird_b, owl, hum,
          canine_bark, canine_whine, canine_growl, canine_howl, canine_yelp, canine_pant, slime_calm, slime_play, slime_sad, slime_angry, serpent_calm, serpent_play, serpent_sad, serpent_angry]
# The sounds that go round and round.
LOOPS = [wind, storm, rain, fire, crickets]


def save(name, make, ends=True):
    """Makes the sound called `name` with the function `make` and writes it to sound/`name`.ogg. With `ends` its first and last moments are softened."""
    global RNG
    RNG = np.random.default_rng(zlib.crc32(name.encode()))
    wave = make()  # the sound
    wave = wave - wave.mean()
    if ends:
        edge = int(0.008 * RATE)  # samples softened at the end
        wave[-edge:] *= np.linspace(1, 0, edge)
    out = ROOT / "sound" / f"{name}.ogg"  # where it goes
    out.parent.mkdir(exist_ok=True)
    data = (loud(wave, 0.8) * 32767).astype("<i2").tobytes()  # as plain samples
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "1", "-fflags", "+bitexact", "-flags:a", "+bitexact", "-map_metadata", "-1", str(out)], input=data, check=True)


if __name__ == "__main__":
    only = sys.argv[1:]  # names asked for; all if none
    jobs = [(f.__name__, f, True) for f in SOUNDS] + [(f.__name__, f, False) for f in LOOPS]  # what to make
    for key, (chords, melody, beat) in TUNES.items():
        assert sum(length for _, length in melody) == (3 if key == "road" else 4) * len(chords), f"{key}: the melody doesn't fit its chords"
        jobs += [(f"music_{key}", lambda c=chords, m=melody, b=beat: tune(c, m, b, False), True), (f"music_{key}_thin", lambda c=chords, m=melody, b=beat: tune(c, m, b, True), True)]
    for name, make, ends in jobs:
        if not only or name in only:
            save(name, make, ends)
