# Draws the menu art in art/ui/menu: the window frame, buttons,
# dropdown arrow, slider, check box and title ornament.
#
#   python tools/ui_art/make_ui.py        (needs numpy and Pillow)
#
# Everything is a small height map lit from the top left, drawn
# 4 times too big and scaled down, so edges are crisp. The parts
# between the corners repeat (window) or stretch (buttons) in
# the game, see resources/theme/menu/.
import os
import sys

import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "art", "ui", "menu")
SS = 4

BRONZE = np.array([0.62, 0.44, 0.24])
GOLD = np.array([0.93, 0.70, 0.30])
STONE = np.array([0.235, 0.255, 0.30])
NAVY = np.array([0.068, 0.092, 0.135])


def grid(w, h):
    y, x = np.mgrid[0:h * SS, 0:w * SS]
    return (x + 0.5) / SS, (y + 0.5) / SS


# Distance to a box with cut corners, negative inside
def cut_box(x, y, x0, y0, x1, y1, cut):
    dx = np.maximum(x0 - x, x - x1)
    dy = np.maximum(y0 - y, y - y1)
    d = np.maximum(dx, dy)
    cx = np.minimum(x - x0, x1 - x)
    cy = np.minimum(y - y0, y1 - y)
    return np.maximum(d, (cut - cx - cy) / np.sqrt(2))


def cover(d):
    return np.clip(0.5 - d * SS, 0, 1)


def smooth(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


# A raised part: flat top, sloped over "width" pixels
def bevel(d, width, height):
    return height * smooth(-d / width)


# Noise that repeats every "period" pixels, -1..1
def tile_noise(w, h, period, scale, seed):
    n = period * SS
    r = np.random.default_rng(seed).standard_normal((n, n))
    f = np.fft.fft2(r)
    k = np.sqrt(np.fft.fftfreq(n)[:, None] ** 2 + np.fft.fftfreq(n)[None, :] ** 2) * SS
    out = np.real(np.fft.ifft2(f * np.exp(-(k * scale) ** 2 * 4)))
    out /= np.abs(out).max()
    return np.tile(out, (h * SS // n + 2, w * SS // n + 2))[:h * SS, :w * SS]


def blur(a, r):
    n0, n1 = a.shape
    k = np.sqrt(np.fft.fftfreq(n0)[:, None] ** 2 + np.fft.fftfreq(n1)[None, :] ** 2) * SS
    return np.real(np.fft.ifft2(np.fft.fft2(a) * np.exp(-(k * r) ** 2 * 20)))


# Color of a lit height map. shine: how metallic each pixel is
def light(height, color, shine):
    gy, gx = np.gradient(height, 1.0 / SS)
    nz = 1.0 / np.sqrt(gx ** 2 + gy ** 2 + 1)
    nx, ny = -gx * nz, -gy * nz
    l = np.array([-0.42, -0.62, 0.66])
    l /= np.linalg.norm(l)
    diffuse = np.clip(nx * l[0] + ny * l[1] + nz * l[2], 0, 1)
    half = l + np.array([0, 0, 1])
    half /= np.linalg.norm(half)
    spec = np.clip(nx * half[0] + ny * half[1] + nz * half[2], 0, 1) ** 22
    flat = l[2]
    shade = 0.30 + 0.70 * diffuse / flat
    out = color * shade[..., None]
    edge = np.clip(spec - half[2] ** 22, 0, 1)
    return out + (edge * shine)[..., None] * np.array([1.0, 0.88, 0.66])


def save(name, rgb, alpha):
    h, w = alpha.shape
    rgb = np.clip(rgb, 0, 1)
    pre = np.dstack([rgb * alpha[..., None], alpha])
    small = pre.reshape(h // SS, SS, w // SS, SS, 4).mean(axis=(1, 3))
    a = small[..., 3:4]
    out = np.dstack([np.where(a > 0, small[..., :3] / np.maximum(a, 1e-5), 0), a])
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(OUT, name))


def mix(a, b, t):
    return a * (1 - t[..., None]) + b * t[..., None]


# The window: soft shadow, stone band with a bronze lip on both
# sides, bronze corner plates with a gold stud, navy inside.
# 320x320: 16 px shadow around, corners 80, 160 px that repeat
# name: the file. fill_alpha: under 1 to see the map through it.
# is_small: short corner plates for low windows.
def make_window(name="window.png", fill_alpha=1.0, is_small=False):
    arm = 40 if is_small else 58
    slant = 40 if is_small else 62
    size, pad, corner = 320, 16, 80
    period = size - 2 * corner
    x, y = grid(size, size)
    a, b = pad, size - pad
    outer = cut_box(x, y, a, a, b, b, 7)
    band = 21.0
    inner = cut_box(x, y, a + band, a + band, b - band, b - band, 5)

    rough = tile_noise(size, size, period, 3.0, 3)
    fine = tile_noise(size, size, period, 0.9, 4)
    wide = tile_noise(size, size, period, 14.0, 5)
    height = bevel(outer, 3.0, 4.0)
    color = np.ones(x.shape + (3,)) * STONE
    color = color * (1 + 0.16 * wide + 0.10 * fine)[..., None]
    height += 0.9 * rough + 0.25 * fine
    shine = np.full(x.shape, 0.05)

    def add_part(d, width, tall, col, shiny, base=3.2):
        nonlocal height, color, shine
        c = cover(d)
        height = height * (1 - c) + (base + bevel(d, width, tall) + 0.10 * fine) * c
        color = mix(color, col * (1 + 0.08 * wide)[..., None], c)
        shine = shine * (1 - c) + shiny * c

#   Lips along the outer and inner edge
    add_part(np.maximum(outer, -(outer + 3.4)), 1.5, 1.4, BRONZE * 0.82, 0.5)
    add_part(np.maximum(-inner - 0.0, inner - 4.2), 1.8, 2.0, BRONZE, 0.8)

#   Corner plates
    for sx in (0, 1):
        for sy in (0, 1):
            u = (x - a) if sx == 0 else (b - x)
            v = (y - a) if sy == 0 else (b - y)
#           only the ends inside the window have cut corners
            arm_u = np.maximum(cut_box(u, v, -30, -30, arm, 24.5, 6), np.maximum(-u, -v) - 1.5)
            arm_v = np.maximum(cut_box(u, v, -30, -30, 24.5, arm, 6), np.maximum(-u, -v) - 1.5)
            plate = np.minimum(arm_u, arm_v)
#           a slanted inner corner instead of a right angle
            plate = np.minimum(plate, np.maximum(np.maximum(-u - 1.5, -v - 1.5), (u + v - slant) / np.sqrt(2)))
            plate = np.maximum(plate, (5 - u - v) / np.sqrt(2))
            add_part(plate, 2.6, 2.6, BRONZE * 1.08, 0.95, 3.6)
            groove = np.abs(plate + 6.2) - 0.8
            c = cover(groove)
            height = height - 1.3 * c
            color = mix(color, BRONZE * 0.45, c * 0.7)
            stud = (np.abs(u - 19) + np.abs(v - 19)) / np.sqrt(2) - 8.0
            add_part(stud, 5.0, 4.6, GOLD * 1.02, 1.0, 5.4)
            for (cu, cv) in (() if is_small else ((46, 11.5), (11.5, 46))):
                add_part(np.hypot(u - cu, v - cv) - 2.6, 2.4, 1.8, GOLD * 0.85, 0.9, 5.2)

    lit = light(height, color, shine)
#   Darker in the corners between parts
    ao = np.clip(blur(height, 3.0) - height, 0, 3) / 3
    lit *= (1 - 0.55 * ao)[..., None]

#   Inside: navy, a shadow from the frame around it
    fill = NAVY * (1 + 0.035 * wide + 0.03 * fine)[..., None]
    fill = fill * (0.62 + 0.38 * smooth(np.clip(-inner / 30, 0, 1)))[..., None]
    lit = mix(lit, fill, cover(inner + 0.2))

    solid = cover(outer)
    d = np.maximum(outer, 0)
    shadow = 0.62 * np.exp(-(d / 7.0) ** 1.5) * smooth((pad - d) / 6)
    alpha = np.maximum(solid, shadow * (1 - solid))
    alpha *= 1 - (1 - fill_alpha) * cover(inner + 0.2)
    save(name, lit * solid[..., None], alpha)

#   The light catches the outer ends of the bottom right plate:
#   the same ends of its neighbors look right
    path = os.path.join(OUT, name)
    px = np.array(Image.open(path))
    e0, e1, n = pad + arm - 8, pad + arm + 8, pad + 5
    px[size - n:size, size - e1:size - e0] = px[size - n:size, e0:e1][:, ::-1]
    px[size - e1:size - e0, size - n:size] = px[e0:e1, size - n:size][::-1]
    Image.fromarray(px).save(path)


# A button, 96x72: stretches between 22 px corners
def make_button(name, top, bottom, rim, rim_shine, glow=0.0, pressed=False, glow_color=GOLD):
    w, h, pad = 96, 72, 4
    x, y = grid(w, h)
    d = cut_box(x, y, pad, pad, w - pad, h - pad, 7)
    rim_w = 3.0
    ring = np.maximum(d, -(d + rim_w))
    height = bevel(ring, 1.4, 1.6)
    shine = np.full(x.shape, rim_shine)
    color = np.ones(x.shape + (3,)) * rim
    lit = light(height, color, shine)
#   a dark line between the rim and the face
    face_d = d + rim_w + 1.6
    t = np.clip((y - pad - 4) / (h - 2 * pad - 8), 0, 1)
    face = np.array(top) * (1 - t)[..., None] + np.array(bottom) * t[..., None]
#   a thin highlight along the top of the face, a shade at the bottom
    edge = np.clip(1 - np.abs(-face_d - 1.2) / 1.2, 0, 1)
    if not pressed:
        face = face * (1 + 0.55 * edge * (1 - t) ** 3)[..., None] + 0.05 * (edge * (1 - t) ** 3)[..., None]
        face = face * (1 - 0.30 * edge * t ** 3)[..., None]
    else:
        face = face * (0.62 + 0.38 * smooth(-face_d / 12))[..., None]
    if glow > 0:
        face = face + (glow * np.exp(face_d / 9.0) * cover(face_d))[..., None] * glow_color
    base = np.ones(x.shape + (3,)) * np.array([0.02, 0.025, 0.035])
    out = mix(base, lit, cover(ring))
    out = mix(out, face, cover(face_d))
    solid = cover(d)
    outd = np.maximum(d, 0)
    shadow = (0.5 if not pressed else 0.3) * np.exp(-(outd / 2.2) ** 1.4) * smooth((pad - outd) / 3)
    alpha = np.maximum(solid, shadow * (1 - solid))
    save(name, out * solid[..., None], alpha)




def make_small_parts():
#   Dropdown arrow
    x, y = grid(24, 24)
    d = np.maximum(np.abs(x - 12) * 0.72 + (y - 16.5) * 0.72, 8.2 - y)
    save("arrow_down.png", np.ones(x.shape + (3,)) * GOLD, cover(d))

#   Slider grabber: a gold diamond on a dark base
    for name, bright in (("grabber.png", 1.0), ("grabber_hover.png", 1.28)):
        x, y = grid(36, 36)
        d = (np.abs(x - 18) + np.abs(y - 18)) / np.sqrt(2) - 10.5
        lit = light(bevel(d + 1.6, 5.0, 4.5), np.ones(x.shape + (3,)) * GOLD * bright, np.full(x.shape, 0.9))
        out = mix(np.zeros_like(lit) + 0.03, lit, cover(d + 1.8))
        save(name, out, cover(d))

#   Check box, off and on, 40x40
    for name, on in (("check_off.png", False), ("check_on.png", True)):
        x, y = grid(40, 40)
        d = cut_box(x, y, 4, 4, 36, 36, 5)
        ring = np.maximum(d, -(d + 2.6))
        out = light(bevel(ring, 1.3, 1.5), np.ones(x.shape + (3,)) * (GOLD * 0.95 if on else BRONZE * 0.95), np.full(x.shape, 0.6))
        out = mix(np.ones_like(out) * np.array([0.03, 0.04, 0.06]), out, cover(ring))
        if on:
#           the tick: two strokes
            def stroke(ax, ay, bx, by, r):
                px, py, vx, vy = x - ax, y - ay, bx - ax, by - ay
                s = np.clip((px * vx + py * vy) / (vx * vx + vy * vy), 0, 1)
                return np.hypot(px - vx * s, py - vy * s) - r
            tick = np.minimum(stroke(12.5, 20.5, 18, 26.5, 2.2), stroke(18, 26.5, 28.5, 13.5, 2.2))
            out = mix(out, GOLD * 1.05, cover(tick))
        save(name, out, cover(d))

#   A green tick for things that are done, 24x24
    x, y = grid(24, 24)
    def tick_part(ax, ay, bx, by):
        px, py, vx, vy = x - ax, y - ay, bx - ax, by - ay
        s = np.clip((px * vx + py * vy) / (vx * vx + vy * vy), 0, 1)
        return np.hypot(px - vx * s, py - vy * s) - 1.9
    save("check.png", np.ones(x.shape + (3,)) * np.array([0.486, 0.769, 0.42]), cover(np.minimum(tick_part(4.5, 12.5, 9.5, 18), tick_part(9.5, 18, 19.5, 6))))

#   Title ornament, 720x24: a line that fades out to both sides
#   with a diamond in the middle
    x, y = grid(720, 24)
    cx = np.abs(x - 360)
    line = np.abs(y - 12) - 1.0
    fade = smooth(1 - (cx - 20) / 330) * (cx > 24)
    a = cover(line) * fade
    big = (cx + np.abs(y - 12)) / np.sqrt(2) - 6.4
    small = (np.abs(cx - 26) + np.abs(y - 12)) / np.sqrt(2) - 2.8
    lit = light(bevel(big, 5.0, 4.0), np.ones(x.shape + (3,)) * GOLD, np.full(x.shape, 0.8))
    col = mix(np.ones(x.shape + (3,)) * BRONZE * 1.35, lit, cover(big))
    a = np.maximum(a, np.maximum(cover(big), cover(small)))
    save("ornament.png", col, a)


# A short sheen to see all of it on one picture
def make_overview():
    names = sorted(f for f in os.listdir(OUT) if f.endswith(".png"))
    sheet = Image.new("RGBA", (1500, 760), (52, 60, 74, 255))
    px, py, row = 10, 10, 0
    for n in names:
        im = Image.open(os.path.join(OUT, n))
        if px + im.width > 1490:
            px, py, row = 10, py + row + 10, 0
        sheet.alpha_composite(im, (px, py))
        px += im.width + 10
        row = max(row, im.height)
    return sheet


make_window()
make_window("window_hud.png", fill_alpha=0.82)
make_window("window_small.png", is_small=True)
make_button("button.png", [0.135, 0.170, 0.235], [0.070, 0.090, 0.130], BRONZE * 0.95, 0.45)
make_button("button_hover.png", [0.200, 0.245, 0.330], [0.105, 0.130, 0.185], GOLD * 1.02, 0.8, 0.09)
make_button("button_pressed.png", [0.070, 0.082, 0.108], [0.105, 0.118, 0.145], GOLD * 0.85, 0.5, 0.05, True)
make_button("button_disabled.png", [0.085, 0.100, 0.130], [0.060, 0.072, 0.095], np.array([0.27, 0.27, 0.29]), 0.05)
make_button("primary.png", [0.520, 0.355, 0.140], [0.290, 0.185, 0.070], GOLD * 1.02, 0.8)
make_button("primary_hover.png", [0.650, 0.455, 0.185], [0.380, 0.250, 0.095], GOLD * 1.12, 1.0, 0.16)
make_button("primary_pressed.png", [0.330, 0.180, 0.050], [0.470, 0.270, 0.080], GOLD * 0.9, 0.5, 0.0, True)
RED = np.array([0.55, 0.26, 0.22])
make_button("danger.png", [0.150, 0.110, 0.125], [0.085, 0.062, 0.075], RED, 0.35)
make_button("danger_hover.png", [0.260, 0.130, 0.130], [0.150, 0.075, 0.080], RED * 1.5, 0.6)
make_button("danger_pressed.png", [0.085, 0.055, 0.062], [0.130, 0.075, 0.080], RED * 1.2, 0.4, 0.0, True)
make_small_parts()
if len(sys.argv) > 1:
    make_overview().save(sys.argv[1])
