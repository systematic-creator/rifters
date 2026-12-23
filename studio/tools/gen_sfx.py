#!/usr/bin/env python3
"""Procedurally generates Extract's OT-027 SFX (no samples, no third-party audio).

Every waveform is synthesized from sines, seeded noise and envelopes with numpy, then encoded
to Ogg Vorbis with ffmpeg. The waveforms are deterministic (fixed seed; the Ogg container stream serial is not). The generated files are
original works dedicated to the public domain (CC0 1.0).

Usage (repo root): python3 studio/tools/gen_sfx.py [outdir]   (default games/extract/art/sfx)
Needs: python3, numpy, ffmpeg (libvorbis).
"""
import os
import subprocess
import sys
import wave

import numpy as np

SR = 44100
RNG = np.random.default_rng(20261204)


def t_(d):
    return np.arange(int(SR * d)) / SR


def noise(d):
    return RNG.standard_normal(int(SR * d))


def lp(x, fc):
    """One-pole low-pass (applied twice for a steeper slope)."""
    a = 1 - np.exp(-2 * np.pi * fc / SR)
    for _ in range(2):
        y = np.empty_like(x)
        s = 0.0
        for i, v in enumerate(x):
            s += a * (v - s)
            y[i] = s
        x = y
    return x


def hp(x, fc):
    return x - lp(x, fc)


def bp(x, lo, hi):
    return hp(lp(x, hi), lo)


def env(n, a, d, shape=3.0):
    """Attack a s, then exponential-ish decay over the rest."""
    t = np.arange(n) / SR
    e = np.where(t < a, t / max(a, 1e-6), np.exp(-shape * (t - a) / max(n / SR - a, 1e-6)))
    return e


def sine(f, d):
    return np.sin(2 * np.pi * f * t_(d))


def sweep(f0, f1, d):
    t = t_(d)
    k = (f1 - f0) / d
    return np.sin(2 * np.pi * (f0 * t + 0.5 * k * t * t))


def add(*xs):
    """Sum signals of different lengths (shorter ones are zero-padded)."""
    out = np.zeros(max(len(x) for x in xs))
    for x in xs:
        out[: len(x)] += x
    return out


def at(buf, x, start):
    i = int(SR * start)
    n = min(len(x), len(buf) - i)
    if n > 0:
        buf[i : i + n] += x[:n]


def norm(x, peak=0.8):
    m = np.max(np.abs(x)) or 1.0
    return x / m * peak


def fade(x, a=0.001, b=0.02):
    n = len(x)
    x = x.copy()
    ia, ib = int(SR * a), int(SR * b)
    x[:ia] *= np.linspace(0, 1, ia)
    x[-ib:] *= np.linspace(1, 0, ib)
    return x


def thud(f=70, d=0.25, gain=1.0):
    return gain * sweep(f * 1.8, f, d) * env(int(SR * d), 0.002, d, 6)


def click(d=0.03, fc=(2000, 6000)):
    return bp(noise(d), *fc) * env(int(SR * d), 0.0005, d, 7)


def metal(freqs, d, gain=1.0):
    return gain * sum(sine(f, d) * env(int(SR * d), 0.001, d, 5) / (i + 1) for i, f in enumerate(freqs))


def step(kind):
    if kind == "heavy":
        return add(thud(55, 0.3), 0.4 * lp(noise(0.3), 400) * env(int(SR * 0.3), 0.002, 0.3, 8))
    if kind == "squeak":
        return add(0.5 * sweep(1800, 2800, 0.12) * env(int(SR * 0.12), 0.01, 0.12, 3), 0.2 * thud(120, 0.08))
    if kind == "tiny":
        return add(metal([2400, 3600], 0.07, 0.5), click(0.02, (3000, 8000)))
    if kind == "fabric":
        return bp(noise(0.35), 300, 2500) * env(int(SR * 0.35), 0.1, 0.35, 3)
    if kind == "shuffle":
        return bp(noise(0.4), 200, 1800) * env(int(SR * 0.4), 0.15, 0.4, 2.5)
    if kind == "chain":
        out = np.zeros(int(SR * 0.5))
        for i in range(7):
            at(out, metal([1500 + 300 * (i % 3), 2300], 0.1, 0.4), 0.04 * i + RNG.random() * 0.02)
        return out
    raise ValueError(kind)


def steps(kind, count=2, gap=0.45):
    out = np.zeros(int(SR * (gap * count + 0.5)))
    for i in range(count):
        at(out, step(kind) * (1 - 0.1 * i), gap * i)
    return out


def make_mob():
    """OT-054: independent seed; never consume the original OT-027 noise stream."""
    rng = np.random.default_rng(20261254)
    sounds = {}

    def air(d, low, high):
        return bp(rng.standard_normal(int(SR * d)), low, high)

    def shaped(x, attack, decay=4.0):
        return x * env(len(x), attack, len(x) / SR, decay)

    def fm(d, carrier, mod, depth, sweep_hz=0):
        t = t_(d)
        phase = 2 * np.pi * (carrier * t + 0.5 * (sweep_hz / d) * t * t)
        return np.sin(phase + depth * np.sin(2 * np.pi * mod * t))

    def eased_loop(x):
        # The same short raised-cosine fade on both boundaries avoids an abrupt seam.
        n = int(0.085 * SR)
        edge = 0.5 - 0.5 * np.cos(np.linspace(0, np.pi, n))
        x = x.copy()
        x[:n] *= edge
        x[-n:] *= edge[::-1]
        return x

    sounds["mob_hit"] = add(thud(76, 0.22), 0.5 * shaped(air(0.22, 90, 700), 0.002, 6))
    sounds["mob_death"] = add(
        0.85 * shaped(air(0.44, 180, 1250), 0.045, 4),
        0.22 * shaped(sweep(210, 65, 0.34), 0.012, 4),
    )
    sounds["mob_step_light"] = shaped(air(0.15, 450, 3450), 0.014, 5)
    sounds["mob_step_heavy"] = add(
        thud(45, 0.28), 0.7 * shaped(air(0.28, 75, 620), 0.01, 5), 0.18 * shaped(air(0.11, 900, 2200), 0.002, 5)
    )

    d = 2.8
    chatter = 0.21 * air(d, 720, 1850)
    for start, pitch, length in ((0.21, 490, 0.12), (0.39, 580, 0.10), (0.50, 640, 0.14),
                                 (1.46, 430, 0.17), (1.72, 510, 0.11), (2.21, 530, 0.18)):
        trill = fm(length, pitch, 46, 0.75, -85)
        at(chatter, shaped(trill + 0.20 * air(length, 1000, 3300), 0.017, 4), start)
    sounds["mob_gremlin_chitter"] = eased_loop(chatter)
    sounds["mob_gremlin_squeal"] = add(
        shaped(fm(0.47, 430, 79, 1.6, 970), 0.022, 2.8),
        0.17 * shaped(air(0.42, 1650, 4350), 0.03, 3),
    )

    d = 3.2
    t = t_(d)
    voice = 0.32 * fm(d, 79, 3.9, 2.7) + 0.21 * fm(d, 167, 5.4, 1.4)
    pulse = (0.55 + 0.28 * np.sin(2 * np.pi * 1.7 * t)) * (0.76 + 0.24 * np.cos(2 * np.pi * 0.57 * t))
    sounds["mob_hollowed_mutter"] = eased_loop(pulse * (voice + 0.46 * air(d, 135, 640)))
    sounds["mob_hollowed_groan"] = shaped(
        0.59 * fm(0.92, 145, 29, 2.5, -58)
        + 0.18 * fm(0.92, 355, 28, 2.9, -128)
        + 0.31 * air(0.92, 180, 1130),
        0.10, 2.5,
    )

    d = 0.72
    creak = shaped(0.45 * fm(d, 205, 37, 3.2, -120) + 0.43 * air(d, 540, 1950), 0.085, 3.5)
    at(creak, shaped(0.25 * air(0.10, 1250, 4300), 0.004, 6), 0.24)
    at(creak, shaped(0.21 * air(0.13, 800, 3300), 0.004, 6), 0.38)
    sounds["mob_thorn_creak"] = creak
    d = 0.29
    t = t_(d)
    rush = np.sin(np.pi * t / d) ** 2
    sounds["mob_thorn_dart"] = rush * (0.85 * air(d, 850, 3750) + 0.19 * sweep(1300, 340, d))

    d = 3.6
    t = t_(d)
    tone = (
        0.46 * fm(d, 196, 0.8, 1.9) + 0.30 * fm(d, 293.66, 0.7, 1.1)
        + 0.10 * fm(d, 587.33, 0.66, 1.5)
    )
    sounds["mob_wisp_hum"] = eased_loop((0.78 + 0.22 * np.cos(2 * np.pi * 0.56 * t)) * tone)
    sounds["mob_wisp_pop"] = add(
        shaped(sweep(730, 1230, 0.16), 0.002, 6),
        0.48 * shaped(sweep(2150, 1480, 0.12), 0.003, 7),
        0.45 * shaped(air(0.055, 1600, 4800), 0.002, 7),
    )

    sounds["mob_husk_clank"] = add(
        metal([657, 1098, 1847, 3293], 0.55, 0.75),
        0.62 * shaped(air(0.083, 640, 3950), 0.003, 7),
        0.42 * thud(103, 0.21),
    )
    sounds["mob_husk_grunt"] = shaped(
        0.56 * fm(0.47, 107, 37, 2.4, -47) + 0.36 * air(0.47, 130, 1020), 0.06, 4.5
    )

    yip = np.zeros(int(SR * 0.54))
    for start, pitch, length in ((0.02, 610, 0.15), (0.23, 480, 0.20)):
        bark = 0.72 * fm(length, pitch, 70, 1.25, 140) + 0.3 * air(length, 520, 2800)
        at(yip, shaped(bark, 0.011, 4.5), start)
    sounds["mob_coyote_yip"] = yip
    d = 0.79
    t = t_(d)
    rasp = 0.57 * fm(d, 94, 30, 3.4, -34) + 0.43 * air(d, 170, 920)
    sounds["mob_coyote_growl"] = shaped((0.67 + 0.33 * np.sin(2 * np.pi * 22 * t)) * rasp, 0.07, 3.3)
    return sounds



def make_container():
    """OT-118: independent seed; never consume the OT-027 or OT-054 noise streams."""
    rng = np.random.default_rng(20261280)
    sounds = {}

    def air(d, low, high):
        return bp(rng.standard_normal(int(SR * d)), low, high)

    def shaped(x, attack, decay=4.0):
        return x * env(len(x), attack, len(x) / SR, decay)

    def eased_loop(x):
        n = int(0.085 * SR)
        edge = 0.5 - 0.5 * np.cos(np.linspace(0, np.pi, n))
        x = x.copy()
        x[:n] *= edge
        x[-n:] *= edge[::-1]
        return x

    # Short wood scrape plus a hinge tick; no heavy impact.
    wood = np.zeros(int(SR * 0.46))
    scrape = shaped(0.85 * air(0.36, 220, 1750) + 0.25 * sweep(340, 210, 0.36), 0.045, 3.0)
    hinge = shaped(0.55 * sweep(980, 640, 0.08) + 0.4 * air(0.08, 700, 2600), 0.004, 6)
    at(wood, scrape, 0.0)
    at(wood, 0.55 * hinge, 0.17)
    at(wood, 0.8 * click(0.022, (1600, 4200)), 0.19)
    sounds["container_open_wood"] = wood

    # Latch click, then a quick dry metal swing.
    metal_open = np.zeros(int(SR * 0.40))
    latch = add(click(0.028, (2400, 7200)), metal([2360, 3180, 4920], 0.09, 0.6))
    swing = add(
        metal([610, 940, 1510], 0.22, 0.7),
        0.32 * shaped(air(0.22, 380, 2100), 0.008, 5),
        0.18 * sweep(880, 460, 0.18) * env(int(SR * 0.18), 0.004, 0.18, 5),
    )
    at(metal_open, latch, 0.0)
    at(metal_open, 0.85 * swing, 0.07)
    sounds["container_open_metal"] = metal_open

    # One distinct lock click, then a low door movement; no prolonged rattle.
    safe = np.zeros(int(SR * 0.50))
    lock = add(click(0.032, (2000, 6400)) * 1.35, metal([1780, 2550, 4040], 0.10, 0.7))
    door = add(
        thud(68, 0.28, 0.85),
        0.4 * shaped(air(0.28, 70, 480), 0.01, 5),
        0.14 * shaped(sweep(260, 130, 0.22), 0.02, 4),
    )
    at(safe, lock, 0.0)
    at(safe, 0.9 * door, 0.11)
    sounds["container_safe_unlock"] = safe

    # Quiet seamless rustle loop for the local hold-to-search cue.
    d = 2.2
    rustle = 0.72 * air(d, 380, 2700)
    for i in range(14):
        start = (0.14 * i + float(rng.random()) * 0.07) % (d - 0.09)
        length = 0.05 + float(rng.random()) * 0.07
        at(rustle, 0.34 * shaped(air(length, 550, 3400), 0.008, 4), start)
    for _ in range(5):
        start = float(rng.random()) * (d - 0.06)
        f = 1400 + float(rng.random()) * 1800
        at(rustle, 0.12 * metal([f, f * 1.6], 0.06, 0.5), start)
    sounds["container_rummage"] = eased_loop(rustle)
    return sounds


def make():
    S = {}

    def tension(root, d=3.2):
        x = sum(sweep(root * m, root * m * 1.5, d) * a for m, a in ((1, 1), (1.5, 0.6), (2.01, 0.4)))
        tr = 0.6 + 0.4 * np.sin(2 * np.pi * 6 * t_(d))
        return x * tr * np.minimum(1, t_(d) / 2.0) * np.exp(-1.2 * np.maximum(t_(d) - 2.4, 0))

    S["chase_slasher"] = tension(180)
    d = 3.4
    S["chase_butcher"] = (
        lp(sum(np.sign(sine(f, d)) for f in (55, 55.7, 82.5)), 300)
        + 0.6 * bp(noise(d), 800, 3000) * (0.5 + 0.5 * np.sin(2 * np.pi * 1.3 * t_(d))) ** 3
    ) * np.minimum(1, t_(d) / 0.5)
    t = t_(d)
    vib = 1 + 0.01 * np.sin(2 * np.pi * 5.5 * t)
    S["chase_calliope"] = sum(
        np.sin(2 * np.pi * f * t * vib) * a for f, a in ((262, 1), (311, 0.9), (392, 0.8), (524, 0.4), (786, 0.2))
    ) * (0.7 + 0.3 * np.sign(np.sin(2 * np.pi * 3 * t)))
    mb = np.zeros(int(SR * d))
    for i, f in enumerate([523, 622, 587, 466, 523, 698, 622, 440, 523, 587]):
        at(mb, metal([f * 1.01, f * 2.02, f * 3.1], 0.7, 1.0), 0.32 * i)
    S["chase_music_box"] = mb
    S["chase_choir"] = (
        sum(sine(f, d) * np.minimum(1, t_(d) / 1.2) for f in (392, 466, 587, 784.5))
        * (0.7 + 0.3 * np.sin(2 * np.pi * 0.7 * t_(d)))
        + 0.4 * bp(noise(d), 1200, 3500) * np.minimum(1, t_(d) / 1.5)
    ) * np.exp(-1.5 * np.maximum(t_(d) - 2.6, 0))
    S["chase_hum"] = (
        sum(sine(f, d) for f in (50, 100, 150, 250)) * (0.8 + 0.2 * np.sign(sine(100, d)))
        + 0.5 * bp(noise(d), 2000, 6000) * (0.5 + 0.5 * np.sign(sine(8, d)))
    ) * np.minimum(1, t_(d) / 0.4)
    dr = np.zeros(int(SR * d))
    for i in range(7):
        at(dr, thud(48, 0.4, 1.0 if i % 2 == 0 else 0.6), 0.45 * i)
    S["chase_drums"] = dr + 0.2 * lp(noise(d), 200)

    S["footsteps_heavy"] = steps("heavy", 2, 0.5)
    S["footsteps_squeak"] = steps("squeak", 3, 0.3)
    S["footsteps_tiny"] = steps("tiny", 4, 0.2)
    S["footsteps_fabric"] = steps("fabric", 2, 0.5)
    S["footsteps_shuffle"] = steps("shuffle", 2, 0.55)
    S["footsteps_chain"] = steps("chain", 2, 0.6)

    d = 0.6
    S["cleaver_swing"] = add(bp(noise(d), 300, 3500) * np.sin(np.pi * np.minimum(1, t_(d) / d)) ** 2, 0.5 * thud(80, 0.3))
    S["mallet_hit"] = add(thud(110, 0.3, 1.2), metal([300, 800], 0.12, 0.3), click(0.02, (500, 2500)) * 0.5)
    sn = np.zeros(int(SR * 0.35))
    for st in (0.0, 0.12):
        at(sn, add(metal([4200, 5300, 6800], 0.1, 0.6), click(0.05, (4000, 9000))), st)
    S["scissors_snip"] = sn
    d = 1.0
    S["ghost_whoosh"] = lp(bp(noise(d), 200, 1800), 1500) * np.sin(np.pi * np.minimum(1, t_(d) / d)) ** 2 * 1.5
    d = 0.6
    S["hook_swing"] = add(
        bp(noise(d), 500, 4000) * np.sin(np.pi * np.minimum(1, t_(d) / d)) ** 2,
        np.pad(metal([1700, 2900, 4300], 0.4, 0.5), (int(SR * 0.15), 0)),
    )[: int(SR * d)]
    d = 1.6
    br = bp(noise(d), 400, 4000) * (t_(d) / d) ** 2.5 * np.exp(-6 * np.maximum(t_(d) - 1.3, 0))
    S["bride_blink"] = br + 0.4 * sine(280, d) * (t_(d) / d) ** 3 * (1 + 0.5 * sine(7, d))
    d = 0.9
    fl = np.zeros(int(SR * d))
    for st, ln in ((0.0, 0.08), (0.14, 0.04), (0.25, 0.1), (0.45, 0.03), (0.55, 0.07)):
        b = (sine(100, ln) + 0.4 * sine(300, ln) + 0.5 * bp(noise(ln), 3000, 9000)) * env(int(SR * ln), 0.002, ln, 2)
        at(fl, b, st)
    S["shade_flicker"] = fl
    ta = np.zeros(int(SR * 0.4))
    at(ta, add(click(0.03, (1500, 7000)), metal([2600, 3900], 0.05, 0.5)), 0.0)
    at(ta, add(click(0.04, (800, 5000)) * 1.4, metal([1800, 2400], 0.09, 0.5)), 0.17)
    S["trap_arm"] = ta
    d = 1.0
    S["trap_snap"] = add(
        metal([620, 1300, 2100, 3400], d, 0.5),
        click(0.06, (1500, 9000)) * 2,
        thud(90, 0.3, 1.2),
    )

    S["item_drop"] = add(thud(75, 0.3), 0.3 * lp(noise(0.3), 900) * env(int(SR * 0.3), 0.003, 0.3, 7))
    S["flashlight_click"] = add(click(0.03, (1500, 7000)), np.pad(0.5 * click(0.025, (800, 4000)), (int(SR * 0.07), 0)))
    fl2 = np.zeros(int(SR * 0.5))
    at(fl2, sine(660, 0.12) * env(int(SR * 0.12), 0.005, 0.12, 2), 0.0)
    at(fl2, sine(660, 0.12) * env(int(SR * 0.12), 0.005, 0.12, 2), 0.2)
    S["battery_low"] = fl2
    S["extract_done"] = add(sine(880, 0.7) * env(int(SR * 0.7), 0.01, 0.7, 2.5), 0.3 * sine(1320, 0.7) * env(int(SR * 0.7), 0.01, 0.7, 3))
    S["ui_click"] = add(0.5 * click(0.012, (2000, 8000)), sine(1400, 0.05) * env(int(SR * 0.05), 0.001, 0.05, 6))
    qc = np.zeros(int(SR * 1.0))
    for i, f in enumerate((784, 988, 1175, 1568)):
        at(qc, metal([f, f * 2], 0.7, 0.6), 0.09 * i)
    S["quest_claimed"] = qc
    sp = np.zeros(int(SR * 0.9))
    for i in range(6):
        f = 3000 + RNG.random() * 1500
        at(sp, add(metal([f, f * 1.5], 0.25, 0.6), click(0.01, (4000, 9000))), 0.07 * i + RNG.random() * 0.03)
    S["shop_purchase"] = sp
    d = 0.9
    S["door_slam"] = add(thud(50, d, 1.5), 0.8 * lp(noise(d), 700) * env(int(SR * d), 0.002, d, 6), click(0.04, (300, 3000)) * 1.5)
    S.update(make_mob())
    S.update(make_container())
    return S


def write(path, x):
    x = np.nan_to_num(x)
    x = fade(norm(x, 0.85))
    pcm = (x * 32767).astype("<i2")
    wav = path + ".wav"
    with wave.open(wav, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    subprocess.run(
        ["ffmpeg", "-loglevel", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", "4", path + ".ogg"], check=True
    )
    os.remove(wav)


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else "games/extract/art/sfx"
    os.makedirs(out, exist_ok=True)
    for name, x in make().items():
        write(os.path.join(out, name), x)
        print("wrote", name)


if __name__ == "__main__":
    main()
