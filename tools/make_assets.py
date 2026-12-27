"""Генератор ассетов DozaAi: логотип, иконка, звуки интерфейса, шрифты.

Запуск:  python tools/make_assets.py
Всё создаётся процедурно — никаких внешних файлов не нужно.
"""
from __future__ import annotations

import shutil
import sys
import wave
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets"
SR = 22050


# ---------------------------------------------------------------- звуки
def _save_wav(path: Path, data: np.ndarray) -> None:
    pcm = (np.clip(data, -1.0, 1.0) * 32767).astype(np.int16)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())


def _tone(freq, dur, kind="sine", decay=12.0, sweep=0.0):
    t = np.arange(int(SR * dur)) / SR
    f = freq * (1.0 + sweep * t)
    phase = 2 * np.pi * np.cumsum(f) / SR
    if kind == "sine":
        x = np.sin(phase)
    elif kind == "square":
        x = np.sign(np.sin(phase)) * 0.6
    else:
        x = np.sin(phase)
    env = np.exp(-t * decay)
    return x * env


def make_sounds() -> None:
    d = ASSETS / "sounds"
    d.mkdir(parents=True, exist_ok=True)

    click = _tone(1500, 0.07, sweep=-0.4, decay=42.0) * 0.55
    click += np.random.default_rng(1).standard_normal(len(click)) * 0.05 * np.exp(-np.arange(len(click)) / SR * 300)
    _save_wav(d / "click.wav", click)

    _save_wav(d / "hover.wav", _tone(880, 0.05, decay=70.0) * 0.22)

    s1 = _tone(659.25, 0.16, decay=9.0) * 0.5
    s2 = _tone(880.0, 0.24, decay=7.0) * 0.5
    success = np.concatenate([s1, np.zeros(int(SR * 0.04)), s2])
    _save_wav(d / "success.wav", success)

    err = _tone(220, 0.28, kind="square", sweep=-0.25, decay=9.0) * 0.4
    _save_wav(d / "error.wav", err)

    notes = [523.25, 659.25, 783.99, 1046.5]
    parts = [_tone(f, 0.12, decay=12.0) * 0.4 for f in notes]
    start = np.concatenate(parts)
    _save_wav(d / "start.wav", start)


# ---------------------------------------------------------------- логотип
def _rounded_mask(size: int, radius: int) -> Image.Image:
    m = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle([0, 0, size - 1, size - 1], radius=radius, fill=255)
    return m


def make_logo() -> None:
    ASSETS.mkdir(parents=True, exist_ok=True)
    size = 1024
    # жёлтый вертикальный градиент
    top = np.array([255, 225, 77], dtype=float)
    bot = np.array([255, 196, 0], dtype=float)
    ys = np.linspace(0, 1, size)[:, None, None]
    grad = (top[None, None, :] * (1 - ys) + bot[None, None, :] * ys)
    grad = np.repeat(grad, size, axis=1).astype(np.uint8)
    img = Image.fromarray(grad, "RGB").convert("RGBA")
    img.putalpha(_rounded_mask(size, 210))

    d = ImageDraw.Draw(img)
    cx, cy = size // 2, size // 2
    r = 330
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(18, 18, 16, 255))
    # блик
    d.arc([cx - r, cy - r, cx + r, cy + r], start=150, end=250, fill=(255, 255, 255, 60), width=14)
    # треугольник play
    pad = 0.16
    tri = [
        (cx - r * 0.28, cy - r * (0.55 - pad)),
        (cx - r * 0.28, cy + r * (0.55 - pad)),
        (cx + r * 0.52, cy),
    ]
    d.polygon(tri, fill=(255, 214, 10, 255))
    # скруглим углы треугольника «обводкой» того же цвета
    for p in tri:
        rr = 22
        d.ellipse([p[0] - rr, p[1] - rr, p[0] + rr, p[1] + rr], fill=(255, 214, 10, 255))
    d.polygon(tri, fill=(255, 214, 10, 255))

    img.save(ASSETS / "logo.png")
    # иконка окна (мультиразмерная)
    icon_sizes = [(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)]
    img.save(ASSETS / "icon.ico", format="ICO", sizes=icon_sizes)
    print("logo/icon готовы")


def make_fonts() -> None:
    d = ASSETS / "fonts"
    d.mkdir(parents=True, exist_ok=True)
    candidates = [
        Path("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"),
        Path("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"),
    ]
    for src in candidates:
        if src.exists():
            shutil.copy(src, d / src.name)
            print("шрифт:", src.name)


if __name__ == "__main__":
    for stream in (sys.stdout, sys.stderr):
        if stream is not None and hasattr(stream, "reconfigure"):
            try:
                stream.reconfigure(encoding="utf-8")
            except (OSError, ValueError):
                pass
    make_sounds()
    make_logo()
    make_fonts()
    print("Ассеты готовы:", ASSETS)
