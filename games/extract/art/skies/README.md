# Skybox art (OT-109): night_fog, dusk, hub_void

Original procedural work, made for Rifters. **License: original work of the
project, no third-party inputs.** No image, texture or photo was used, copied,
traced or sampled. The 18 faces were uploaded as Open Cloud Image assets and
wired into `VisualPresets` (Slasher Town and Forest Cabin use `night_fog`, Dust
Creek uses `dusk`, the hub uses `hub_void`). IDs live in
[upload-manifest.json](upload-manifest.json) and [`../asset-record.json`](../asset-record.json).
`preview.png` is not an upload. See [`../README.md`](../README.md).

| Folder | Mood | Main features |
|---|---|---|
| `night_fog/` | Slasher Town, Forest Cabin | Deep blue-black zenith, a soft moon glow (no disc, because Roblox draws the moon), faint cloud bands, sparse stars that fade out near the horizon. The horizon has no hard line: below it, the sky fades into the fog colour, so the Atmosphere supplies the edge. |
| `dusk/` | Dust Creek | Orange-to-violet gradient, high streaky clouds lit warm from below near the sun, a low sun glow about 3° above the horizon for ClockTime 17.9 (no disc, because Roblox draws the sun). |
| `hub_void/` | Hub | A starry void (6, 8, 20) with a tilted band of faint nebula whose hue walks through the faction accent colours (gold, cyan, magenta, violet, amber). The stars are sparse and dim so Roblox's own `StarCount = 5000` still reads on top. |

Each folder has six 1024 x 1024 RGB PNG faces: `bk`, `dn`, `ft`, `lf`, `rt` and `up`. Each face is
under 350 KB; the limit is 1.5 MB. [`preview.png`](preview.png) shows all three skies as unfolded
crosses: `up`, then `lf ft rt bk` in a row, then `dn`.

## How they were made

`skygen.py` (below) computes each face pixel's view direction and colours it from functions of
that direction only. Those functions are:

- elevation gradients
- seeded 3D value-noise fBm, sampled on the unit sphere, for clouds and nebula
- one-candidate-per-cell 3D star points
- exponential glows toward the moon or sun

A 4 x 4 ordered dither of one 8-bit step stops banding in the dark gradients. The generator
is deterministic (seed `20261206`), so re-running it reproduces the same files:

```sh
python3 -I skygen.py games/extract/art/skies
```

## Face orientation (please check when wiring)

The faces follow the usual six-image skybox layout, seen from inside the cube:

- `ft` looks toward -Z, `rt` toward +X, `bk` toward +Z and `lf` toward -X.
- On each side face, up is +Y.
- The bottom edge of `up` meets the top edge of `ft`, and the top edge of `dn` meets the bottom edge of `ft`.

I could not confirm in Studio that Roblox's `Sky` uses this exact layout for its six fields:

- **Seam at the top or bottom only:** turn `up.png` or `dn.png` in 90° steps.
- **Dusk sun on the wrong side:** in this layout the sun is toward +X (the `rt` face). If it doesn't line up with `Lighting`'s sun at ClockTime 17.9, swap `ft` with `bk` and `lf` with `rt`, and turn `up` and `dn` by 180°.

The night moon glow is at azimuth 35° (between `ft` and `rt`) and elevation 38°. It is meant as a soft
light area, not a match for the moon's exact position.

## Seam check

Because every pixel depends only on its direction, the faces meet with no seams by construction.
I also checked it numerically with `seamcheck.py` (below). For each of the 12 cube edges, it takes
the mean absolute difference (0-255) between the two touching pixel rows, and compares it with two
neighbouring columns inside a face:

| Sky | Worst of the 12 edges | Neighbouring columns inside a face |
|---|---:|---:|
| night_fog | 0.72 | 0.43 |
| dusk | 0.51 | 0.40 |
| hub_void | 0.63 | 0.51 |

Every edge differs by less than one 8-bit step, the same level as two neighbouring columns inside a
face (mostly the dither). The unfolded crosses in `preview.png` also show no visible break. I did not
check this in Studio.

## skygen.py

```python
#!/usr/bin/env python3
"""Procedural skybox faces for Rifters (OT-109). Original work, no inputs.

Every pixel of every face is a function of its view direction only, so the six
faces meet without seams by construction. Usage: python3 skygen.py <out_dir>
"""
import sys
import os
import numpy as np
from PIL import Image, ImageDraw

N = 1024
FACES = ("ft", "rt", "bk", "lf", "up", "dn")


def directions(face, n=N):
    # pixel centres; u to the right, v up (image row 0 is v = +1)
    c = (np.arange(n) + 0.5) / n * 2 - 1
    u, v = np.meshgrid(c, -c)
    one = np.ones_like(u)
    x, y, z = {
        "ft": (u, v, -one),  # looking -Z, right is +X
        "bk": (-u, v, one),  # looking +Z, right is -X
        "rt": (one, v, u),  # looking +X, right is +Z
        "lf": (-one, v, -u),  # looking -X, right is -Z
        "up": (u, one, v),  # bottom edge meets ft's top edge
        "dn": (u, -one, -v),  # top edge meets ft's bottom edge
    }[face]
    d = np.stack([x, y, z], -1)
    return d / np.linalg.norm(d, axis=-1, keepdims=True)


# ---- 3D value noise (seeded, deterministic) ---------------------------------
rng = np.random.default_rng(20261206)
PERM = rng.permutation(256)
PERM = np.concatenate([PERM, PERM])
VALS = rng.random(256)


def _hash(ix, iy, iz):
    return VALS[PERM[(PERM[(PERM[ix & 255] + iy) & 255] + iz) & 255]]


def value_noise(p):
    i = np.floor(p).astype(np.int64)
    f = p - i
    f = f * f * (3 - 2 * f)
    out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (
                    (f[..., 0] if dx else 1 - f[..., 0])
                    * (f[..., 1] if dy else 1 - f[..., 1])
                    * (f[..., 2] if dz else 1 - f[..., 2])
                )
                out = out + w * _hash(i[..., 0] + dx, i[..., 1] + dy, i[..., 2] + dz)
    return out


def fbm(p, octaves=5, lacunarity=2.03, gain=0.5):
    total, amp, norm = 0, 1.0, 0
    for o in range(octaves):
        total = total + amp * value_noise(p * (lacunarity**o) + o * 17.3)
        norm += amp
        amp *= gain
    return total / norm


def stars(d, scale, chance, size, seed):
    """Sparse point stars: one candidate per 3D cell, kept inside the cell."""
    p = d * scale
    cell = np.floor(p).astype(np.int64)
    h = lambda k: _hash(cell[..., 0] + 31 * k + seed, cell[..., 1] + 7 * k, cell[..., 2] + 13 * k)
    centre = cell + 0.25 + 0.5 * np.stack([h(1), h(2), h(3)], -1)
    dist = np.linalg.norm(p - centre, axis=-1)
    on = h(4) < chance
    bright = 0.35 + 0.65 * h(5) ** 3
    return np.where(on, bright * np.exp(-((dist / size) ** 2)), 0.0)


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    t = np.asarray(t)[..., None]
    return a * (1 - t) + b * t


def rgb(*c):
    return np.array(c, dtype=np.float64) / 255


def glow_towards(d, azimuth_deg, elevation_deg):
    az, el = np.radians(azimuth_deg), np.radians(elevation_deg)
    # azimuth 0 = -Z (ft), 90 = +X (rt)
    t = np.array([np.sin(az) * np.cos(el), np.sin(el), -np.cos(az) * np.cos(el)])
    return np.clip(d @ t, -1, 1)


# ---- skies ------------------------------------------------------------------
def night_fog(d):
    y = d[..., 1]
    zenith, mid, low = rgb(4, 6, 16), rgb(14, 20, 42), rgb(34, 42, 66)
    col = mix(low, mid, smoothstep(-0.05, 0.35, y))
    col = mix(col, zenith, smoothstep(0.3, 0.95, y))
    # below the horizon: the fog colour, darkening slowly (no hard line)
    col = mix(col, rgb(22, 26, 42), smoothstep(0.0, -0.6, y))
    # faint cloud bands, stretched horizontally
    q = d * np.array([2.2, 7.0, 2.2])
    bands = fbm(q * 1.4, 5)
    cloud = smoothstep(0.52, 0.78, bands) * smoothstep(-0.05, 0.12, y) * (1 - smoothstep(0.3, 0.65, y))
    col = mix(col, rgb(52, 60, 88), cloud * 0.55)
    # soft moon glow (no disc: Roblox draws the moon)
    m = glow_towards(d, 35, 38)
    glow = np.exp((m - 1) * 9) * 0.55 + np.exp((m - 1) * 60) * 0.35
    col = col + glow[..., None] * rgb(120, 140, 190)
    # sparse stars, faded near the horizon and behind clouds
    s = stars(d, 140, 0.06, 0.14, 11) * smoothstep(0.08, 0.4, y) * (1 - cloud * 0.9)
    col = col + s[..., None] * rgb(200, 214, 255)
    return col


def dusk(d):
    y = d[..., 1]
    sun = glow_towards(d, 90, 3)  # low sun toward +X (rt); see README
    toward = (sun + 1) / 2
    horizon = mix(rgb(200, 110, 70), rgb(255, 168, 86), toward**3)
    mid = mix(rgb(120, 76, 120), rgb(214, 120, 96), toward**2)
    zenith = rgb(52, 40, 96)
    col = mix(horizon, mid, smoothstep(0.02, 0.28, y))
    col = mix(col, zenith, smoothstep(0.15, 1.05, y) ** 0.8)
    col = mix(col, rgb(92, 58, 56), smoothstep(0.0, -0.5, y))
    # high streaky clouds lit from below: warm undersides, darker violet tops
    q = d * np.array([1.6, 9.0, 1.6])
    streak = fbm(q * 1.2 + 3.1, 5)
    clouds = smoothstep(0.5, 0.75, streak) * smoothstep(0.06, 0.2, y) * (1 - smoothstep(0.2, 0.6, y))
    lit = mix(rgb(150, 86, 120), rgb(255, 176, 110), toward**2 * (1 - smoothstep(0.1, 0.5, y)) + 0.15)
    col = mix(col, lit, clouds * 0.75)
    # sun glow (Roblox draws the sun disc)
    col = col + (np.exp((sun - 1) * 14) * 0.5)[..., None] * rgb(255, 196, 120)
    col = col + (np.exp((sun - 1) * 90) * 0.4)[..., None] * rgb(255, 230, 180)
    return col


# faction accents (Factions/*.luau booth.accent), softened for the nebula
NEBULA = [rgb(230, 190, 80), rgb(80, 220, 255), rgb(255, 60, 200), rgb(176, 120, 255), rgb(255, 176, 70)]


def hub_void(d):
    col = np.broadcast_to(rgb(6, 8, 20), d.shape).copy()
    # a tilted galactic band carries the nebula
    n = np.array([0.25, 0.92, 0.3])
    n = n / np.linalg.norm(n)
    band = np.exp(-((d @ n) / 0.32) ** 2)
    dust = fbm(d * 2.6 + 5.0, 6)
    detail = fbm(d * 7.0 + 9.0, 4)
    density = np.clip(band * smoothstep(0.38, 0.8, dust) * (0.6 + 0.6 * detail), 0, 1)
    # hue walks slowly around the faction colours
    hue = fbm(d * 1.3 + 2.0, 3) * len(NEBULA) * 1.6
    i0 = np.floor(hue).astype(int) % len(NEBULA)
    i1 = (i0 + 1) % len(NEBULA)
    t = hue - np.floor(hue)
    palette = np.stack(NEBULA)
    tint = mix(palette[i0], palette[i1], smoothstep(0, 1, t))
    col = col + tint * (density * 0.4)[..., None]
    col = col + rgb(70, 78, 120) * (band * 0.06)[..., None]
    # sparse, dim stars: Roblox's own StarCount draws on top
    s = stars(d, 160, 0.05, 0.13, 23) * (0.55 + 0.45 * band)
    col = col + s[..., None] * rgb(220, 228, 255) * 0.75
    return col


SKIES = {"night_fog": night_fog, "dusk": dusk, "hub_void": hub_void}

# 4x4 ordered dither (one 8-bit step peak to peak): breaks banding in dark gradients
BAYER = (
    np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], dtype=np.float64) / 16 - 0.5 + 1 / 32
)


def to_image(col, n=N):
    dither = np.tile(BAYER, (n // 4, n // 4))[..., None]
    out = np.clip(col * 255 + dither, 0, 255).round().astype(np.uint8)
    return Image.fromarray(out, "RGB")


def main(out):
    previews = {}
    for name, fn in SKIES.items():
        folder = os.path.join(out, name)
        os.makedirs(folder, exist_ok=True)
        faces = {}
        for face in FACES:
            img = to_image(fn(directions(face)))
            img.save(os.path.join(folder, face + ".png"), optimize=True)
            faces[face] = img
        previews[name] = faces
    # preview strip: one horizontal cross per sky, side by side
    s = 192
    cross_w, cross_h = 4 * s, 3 * s
    strip = Image.new("RGB", (3 * cross_w + 4 * 16, cross_h + 48), (24, 24, 28))
    draw = ImageDraw.Draw(strip)
    for k, (name, faces) in enumerate(previews.items()):
        ox = 16 + k * (cross_w + 16)
        small = {f: faces[f].resize((s, s), Image.LANCZOS) for f in FACES}
        for col, f in enumerate(("lf", "ft", "rt", "bk")):
            strip.paste(small[f], (ox + col * s, 32 + s))
        strip.paste(small["up"], (ox + s, 32))
        strip.paste(small["dn"], (ox + s, 32 + 2 * s))
        draw.text((ox, 10), name + "  (cross: up / lf ft rt bk / dn)", fill=(230, 230, 236))
    strip.save(os.path.join(out, "preview.png"), optimize=True)


if __name__ == "__main__":
    main(sys.argv[1])
```

## seamcheck.py

```python
"""Numeric seam check: mean absolute difference (0-255) between touching edge rows."""
import sys
import numpy as np
from PIL import Image
d = sys.argv[1]
f = {k: np.asarray(Image.open(f"{d}/{k}.png")).astype(int) for k in ("ft","rt","bk","lf","up","dn")}
L, R, T, B = (lambda a: a[:, 0]), (lambda a: a[:, -1]), (lambda a: a[0]), (lambda a: a[-1])
pairs = {
 "ft|rt": (R(f["ft"]), L(f["rt"])), "rt|bk": (R(f["rt"]), L(f["bk"])),
 "bk|lf": (R(f["bk"]), L(f["lf"])), "lf|ft": (R(f["lf"]), L(f["ft"])),
 "up/ft": (B(f["up"]), T(f["ft"])), "dn\\ft": (T(f["dn"]), B(f["ft"])),
 "up/bk": (T(f["up"])[::-1], T(f["bk"])), "up/rt": (R(f["up"])[::-1], T(f["rt"])),
 "up/lf": (L(f["up"]), T(f["lf"])), "dn\\bk": (B(f["dn"])[::-1], B(f["bk"])),
 "dn\\rt": (R(f["dn"]), B(f["rt"])), "dn\\lf": (L(f["dn"])[::-1], B(f["lf"])),
}
inner = np.abs(f["ft"][:, 511] - f["ft"][:, 512]).mean()
worst = 0
for k, (a, b) in pairs.items():
    m = np.abs(a - b).mean(); worst = max(worst, m)
    print(f"{k:7s} {m:5.2f}")
print(f"worst seam {worst:.2f}; neighbour columns inside a face {inner:.2f}")
```
