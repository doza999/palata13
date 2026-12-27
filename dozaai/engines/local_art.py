"""Локальный генератор DozaAi: процедурное построение кадров.

Строит «нейро-кинематографичные» базовые изображения сцен (градиенты, туманности,
силуэты города/гор/леса/моря/космоса и т.д.) и отдаёт кадры с эффектом Кена Бёрнса,
зерном и виньеткой. Работает полностью оффлайн и без лимитов.
"""
from __future__ import annotations

import math
from typing import List, Optional, Tuple

import numpy as np
from PIL import Image, ImageDraw

from .palettes import RGB, palette_for

# ----------------------------------------------------------------------------


def _lerp_stops(stops: List[RGB], t: float) -> np.ndarray:
    t = float(np.clip(t, 0.0, 1.0))
    n = len(stops) - 1
    x = t * n
    i = min(int(x), n - 1)
    f = x - i
    a = np.array(stops[i], dtype=float)
    b = np.array(stops[i + 1], dtype=float)
    return a + (b - a) * f


def _smooth_noise(rng: np.random.Generator, size: int, rough: float = 0.5) -> np.ndarray:
    """Сгенерировать сглаженный одномерный шум строго длины size."""
    size = max(1, int(size))
    out = rng.random(size)
    k = max(1, min(size, int(size * rough / 8)))
    if k > 1:
        kernel = np.ones(k, dtype=float) / k
        for _ in range(3):
            # mode="same" сохраняет длину и для чётного, и для нечётного k.
            out = np.convolve(out, kernel, mode="same")
    span = float(out.max() - out.min())
    if span > 1e-9:
        out = (out - out.min()) / span
    else:
        out = np.full(size, 0.5, dtype=float)
    return out


def _gradient(w: int, h: int, stops: List[RGB], rng: np.random.Generator, wobble: float = 0.05) -> np.ndarray:
    ys = np.linspace(0.0, 1.0, h)[:, None]
    xs = np.linspace(0.0, 1.0, w)[None, :]
    phase = rng.random() * math.tau
    t = ys + wobble * np.sin(xs * math.tau * 1.5 + phase) + wobble * 0.5 * np.sin(xs * math.tau * 4.0 + phase * 2)
    t = np.clip(t, 0.0, 1.0)
    img = np.zeros((h, w, 3), dtype=float)
    for c in range(3):
        xp = np.linspace(0.0, 1.0, len(stops))
        fp = [s[c] for s in stops]
        img[:, :, c] = np.interp(t, xp, fp)
    return img


def _glow_blobs(w: int, h: int, stops: List[RGB], rng: np.random.Generator, n: int = 7) -> np.ndarray:
    """Мягкие светящиеся пятна-туманности (screen blending)."""
    lw, lh = max(16, w // 20), max(12, h // 20)
    field = np.zeros((lh, lw, 3), dtype=float)
    yy, xx = np.mgrid[0:lh, 0:lw]
    for _ in range(n):
        cx, cy = rng.random() * lw, rng.random() * lh
        r = (0.15 + rng.random() * 0.45) * lw
        col = np.array(stops[int(rng.integers(min(2, len(stops) - 1), len(stops)))], dtype=float)
        d2 = (xx - cx) ** 2 + ((yy - cy) * (lw / lh)) ** 2
        blob = np.exp(-d2 / (2.0 * r * r)) * (0.25 + rng.random() * 0.45)
        field += blob[:, :, None] * col[None, None, :]
    blob_img = Image.fromarray(np.clip(field, 0, 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
    return np.asarray(blob_img, dtype=float)


def _screen(base: np.ndarray, top: np.ndarray, strength: float = 1.0) -> np.ndarray:
    b = base / 255.0
    t = top / 255.0
    out = 1.0 - (1.0 - b) * (1.0 - t * strength)
    return np.clip(out * 255.0, 0, 255)


def _stars(draw: ImageDraw.ImageDraw, w: int, h: int, rng: np.random.Generator, n: int, ymax: float = 1.0, color=(255, 255, 255)) -> None:
    for _ in range(n):
        x = rng.random() * w
        y = rng.random() * h * ymax
        r = rng.random() * 1.6 + 0.3
        a = int(120 + rng.random() * 135)
        draw.ellipse([x - r, y - r, x + r, y + r], fill=color + (a,))


def _disc(draw: ImageDraw.ImageDraw, cx: float, cy: float, r: float, color: RGB, glow: bool = True) -> None:
    if glow:
        for i in range(6, 0, -1):
            rr = r * (1.0 + i * 0.35)
            alpha = int(14 + 10 * (6 - i))
            draw.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=color + (alpha,))
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=color + (255,))


# --------------------------- элементы сцен ----------------------------------


def _el_city(ov: Image.Image, w: int, h: int, stops: List[RGB], accent: RGB, rng: np.random.Generator) -> None:
    d = ImageDraw.Draw(ov)
    dark = tuple(int(c * 0.35) for c in stops[0])
    mid = tuple(int(c * 0.6) for c in stops[0])
    # дальний слой
    x = -20
    while x < w + 20:
        bw = 40 + rng.random() * 90
        bh = h * (0.18 + rng.random() * 0.3)
        d.rectangle([x, h - bh, x + bw, h], fill=mid + (255,))
        x += bw + rng.random() * 24
    # передний слой + окна
    x = -30
    while x < w + 30:
        bw = 50 + rng.random() * 110
        bh = h * (0.28 + rng.random() * 0.5)
        top = h - bh
        d.rectangle([x, top, x + bw, h], fill=dark + (255,))
        if rng.random() < 0.4:
            d.line([x + bw / 2, top, x + bw / 2, top - 14 - rng.random() * 30], fill=dark + (255,), width=2)
        cols = max(2, int(bw / 18))
        rows = max(3, int(bh / 26))
        for ci in range(cols):
            for ri in range(rows):
                if rng.random() < 0.32:
                    wx = x + 6 + ci * (bw - 10) / cols
                    wy = top + 8 + ri * (bh - 14) / rows
                    d.rectangle([wx, wy, wx + 4, wy + 6], fill=accent + (int(120 + rng.random() * 120),))
        x += bw + rng.random() * 30


def _ridge_points(w: int, h: float, rng: np.random.Generator, base: float, amp: float) -> List[Tuple[float, float]]:
    steps = 26
    noise = _smooth_noise(rng, steps, rough=0.6)
    xs = np.linspace(0, w, steps)
    ys = base - noise * amp
    pts = [(float(x), float(y)) for x, y in zip(xs, ys)]
    return pts


def _el_mountains(ov: Image.Image, w: int, h: int, stops: List[RGB], rng: np.random.Generator) -> None:
    d = ImageDraw.Draw(ov)
    far = tuple(int(c * 0.55) for c in stops[1])
    near = tuple(int(c * 0.3) for c in stops[0])
    pts = _ridge_points(w, h, rng, h * 0.55, h * 0.34) + [(w, h), (0, h)]
    d.polygon(pts, fill=far + (255,))
    pts2 = _ridge_points(w, h, rng, h * 0.72, h * 0.3) + [(w, h), (0, h)]
    d.polygon(pts2, fill=near + (255,))
    # снежные шапки
    for p in pts[::6]:
        x, y = p
        if y < h * 0.42:
            r = 16 + rng.random() * 22
            d.polygon([(x - r, y + r * 0.7), (x + r, y + r * 0.7), (x, y - r * 0.4)], fill=(245, 248, 255, 200))


def _el_forest(ov: Image.Image, w: int, h: int, stops: List[RGB], rng: np.random.Generator) -> None:
    d = ImageDraw.Draw(ov)
    for layer in range(3):
        base_y = h * (0.66 + layer * 0.12)
        col = tuple(int(c * (0.35 + layer * 0.18)) for c in stops[1])
        count = int(w / (26 - layer * 4))
        for i in range(count):
            x = rng.random() * w
            th = (40 + rng.random() * 90) * (0.6 + layer * 0.35)
            tw = th * 0.5
            d.polygon([(x - tw, base_y), (x + tw, base_y), (x, base_y - th)], fill=col + (255,))


def _el_sea(ov: Image.Image, w: int, h: int, stops: List[RGB], accent: RGB, rng: np.random.Generator) -> None:
    d = ImageDraw.Draw(ov)
    horizon = h * 0.62
    water = tuple(int(c * 0.45) for c in stops[1])
    d.rectangle([0, horizon, w, h], fill=water + (255,))
    # полосы воды
    for i in range(26):
        y = horizon + rng.random() * (h - horizon)
        x0 = rng.random() * w
        ln = 30 + rng.random() * 140
        col = stops[2] if rng.random() < 0.4 else accent
        d.line([x0, y, x0 + ln, y], fill=col + (int(40 + rng.random() * 70),), width=2)
    # солнце и отражение
    sx, sy, sr = w * (0.6 + rng.random() * 0.2), h * 0.34, h * (0.06 + rng.random() * 0.05)
    _disc(d, sx, sy, sr, accent)
    for i in range(14):
        t = i / 14.0
        y = horizon + t * (h - horizon)
        half = sr * (1.2 + t * 2.4) * (0.5 + rng.random() * 0.5)
        d.line([sx - half, y, sx + half, y], fill=accent + (int(90 * (1 - t)),), width=3)


def _el_desert(ov: Image.Image, w: int, h: int, stops: List[RGB], accent: RGB, rng: np.random.Generator) -> None:
    d = ImageDraw.Draw(ov)
    _disc(d, w * 0.72, h * 0.3, h * 0.09, accent)
    xs = np.linspace(0, w, 40)
    for layer in range(3):
        base = h * (0.55 + layer * 0.14)
        amp = h * (0.05 + rng.random() * 0.05)
        phase = rng.random() * math.tau
        ys = base + amp * np.sin(xs / w * math.tau * (1 + layer) + phase)
        pts = [(float(x), float(y)) for x, y in zip(xs, ys)] + [(w, h), (0, h)]
        col = stops[1 + min(layer, len(stops) - 2)]
        d.polygon(pts, fill=tuple(int(c * (0.5 + layer * 0.25)) for c in col) + (255,))


def _el_space(ov: Image.Image, w: int, h: int, stops: List[RGB], accent: RGB, rng: np.random.Generator) -> None:
    d = ImageDraw.Draw(ov)
    _stars(d, w, h, rng, 220, ymax=1.0)
    # планета
    px, py, pr = w * (0.68 + rng.random() * 0.12), h * (0.3 + rng.random() * 0.15), h * (0.1 + rng.random() * 0.06)
    _disc(d, px, py, pr, tuple(int(c * 0.8) for c in stops[2]))
    # кольцо
    ring = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    rd = ImageDraw.Draw(ring)
    rd.ellipse([px - pr * 1.9, py - pr * 0.62, px + pr * 1.9, py + pr * 0.62], outline=accent + (170,), width=6)
    ring = ring.rotate(-18, center=(px, py))
    ov.alpha_composite(ring)
    # кратеры
    for _ in range(7):
        a = rng.random() * math.tau
        rr = rng.random() * pr * 0.7
        cx, cy = px + math.cos(a) * rr, py + math.sin(a) * rr
        cr = pr * (0.05 + rng.random() * 0.1)
        d.ellipse([cx - cr, cy - cr, cx + cr, cy + cr], fill=tuple(int(c * 0.55) for c in stops[2]) + (255,))


def _el_moon(ov: Image.Image, w: int, h: int, stops: List[RGB], accent: RGB, rng: np.random.Generator) -> None:
    d = ImageDraw.Draw(ov)
    _stars(d, w, h, rng, 160)
    mx, my, mr = w * (0.5 + rng.random() * 0.25), h * (0.26 + rng.random() * 0.12), h * (0.08 + rng.random() * 0.05)
    _disc(d, mx, my, mr, (240, 240, 250))
    for _ in range(9):
        a = rng.random() * math.tau
        rr = rng.random() * mr * 0.75
        cx, cy = mx + math.cos(a) * rr, my + math.sin(a) * rr
        cr = mr * (0.06 + rng.random() * 0.12)
        d.ellipse([cx - cr, cy - cr, cx + cr, cy + cr], fill=(200, 200, 220, 255))


def _el_sun(ov: Image.Image, w: int, h: int, stops: List[RGB], accent: RGB, rng: np.random.Generator) -> None:
    d = ImageDraw.Draw(ov)
    sx, sy, sr = w * (0.5 + rng.random() * 0.2), h * (0.5 + rng.random() * 0.1), h * (0.1 + rng.random() * 0.06)
    _disc(d, sx, sy, sr, accent)
    # облака
    for _ in range(12):
        cx = rng.random() * w
        cy = h * (0.15 + rng.random() * 0.45)
        cw = 60 + rng.random() * 180
        ch = 10 + rng.random() * 22
        d.ellipse([cx - cw, cy - ch, cx + cw, cy + ch], fill=(255, 255, 255, int(18 + rng.random() * 30)))


def _el_abstract(ov: Image.Image, w: int, h: int, stops: List[RGB], accent: RGB, rng: np.random.Generator) -> None:
    d = ImageDraw.Draw(ov)
    for i in range(9):
        col = stops[1 + (i % (len(stops) - 2))]
        base = h * (0.15 + rng.random() * 0.7)
        amp = h * (0.04 + rng.random() * 0.1)
        freq = 1 + rng.random() * 3
        phase = rng.random() * math.tau
        xs = np.linspace(0, w, 60)
        ys = base + amp * np.sin(xs / w * math.tau * freq + phase)
        pts = [(float(x), float(y)) for x, y in zip(xs, ys)]
        d.line(pts, fill=col + (110,), width=int(6 + rng.random() * 22))
    for _ in range(8):
        r = 8 + rng.random() * 60
        x, y = rng.random() * w, rng.random() * h
        d.ellipse([x - r, y - r, x + r, y + r], outline=accent + (90,), width=3)


def _el_rain(ov: Image.Image, w: int, h: int, stops: List[RGB], accent: RGB, rng: np.random.Generator) -> None:
    d = ImageDraw.Draw(ov)
    for _ in range(220):
        x = rng.random() * w
        y = rng.random() * h
        ln = 14 + rng.random() * 30
        d.line([x, y, x - ln * 0.25, y + ln], fill=(200, 215, 235, int(40 + rng.random() * 60)), width=2)


_ELEMENT_FUNCS = {
    "city": _el_city,
    "mountains": _el_mountains,
    "forest": _el_forest,
    "sea": _el_sea,
    "desert": _el_desert,
    "space": _el_space,
    "moon": _el_moon,
    "sun": _el_sun,
    "abstract": _el_abstract,
    "rain": _el_rain,
}


def make_base_art(
    style_key: str,
    text: str,
    seed: int,
    w: int = 1920,
    h: int = 1080,
    element: Optional[str] = None,
) -> Image.Image:
    """Построить базовый кадр сцены (PIL RGB).

    ``element`` позволяет конвейеру использовать элемент, выбранный сценаристом,
    вместо повторного угадывания по английскому служебному промпту.
    """
    w, h = max(16, int(w)), max(16, int(h))
    pal = palette_for(style_key, text)
    stops = pal["stops"]
    accent = pal["accent"]
    element = element or pal["element"]
    if element not in _ELEMENT_FUNCS:
        element = "abstract"
    rng = np.random.default_rng(seed)

    img = _gradient(w, h, stops, rng)
    img = _screen(img, _glow_blobs(w, h, stops, rng), strength=0.75)

    base = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).convert("RGBA")
    ov = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    fn = _ELEMENT_FUNCS.get(element, _el_abstract)
    fn(ov, w, h, stops, accent, rng)
    base.alpha_composite(ov)

    arr = np.asarray(base.convert("RGB"), dtype=float)
    # зерно
    arr += rng.normal(0, 3.5, (h, w, 1))
    # виньетка
    yy, xx = np.mgrid[0:h, 0:w]
    cx, cy = w / 2, h / 2
    dist = np.sqrt(((xx - cx) / (w * 0.72)) ** 2 + ((yy - cy) / (h * 0.72)) ** 2)
    vig = np.clip(1.0 - 0.32 * np.clip(dist - 0.55, 0, None) ** 1.4, 0.55, 1.0)
    arr *= vig[:, :, None]
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB")


# ----------------------------------------------------------------------------


class FrameRenderer:
    """Кадры сцены из базового изображения: Кен Бёрнс + зерно + виньетка."""

    def __init__(
        self,
        base: Image.Image,
        w: int,
        h: int,
        seed: int = 0,
        zoom0: float = 1.0,
        zoom1: float = 1.16,
        reverse: bool = False,
    ) -> None:
        self.w, self.h = max(2, int(w)), max(2, int(h))
        w, h = self.w, self.h
        base = base.convert("RGB")
        bw, bh = base.size
        need = max(w * zoom1 / bw, h * zoom1 / bh, 1.0)
        if need > 1.0:
            base = base.resize((math.ceil(bw * need), math.ceil(bh * need)), Image.LANCZOS)
        self.base = base
        bw, bh = base.size
        self.zoom0, self.zoom1 = zoom0, zoom1
        rng = np.random.default_rng(seed)
        # направление панорамы
        ang = rng.random() * math.tau
        span = 0.10
        self.dx = math.cos(ang) * span
        self.dy = math.sin(ang) * span * 0.6
        self.reverse = reverse
        # виньетка
        yy, xx = np.mgrid[0:h, 0:w]
        dist = np.sqrt(((xx - w / 2) / (w * 0.72)) ** 2 + ((yy - h / 2) / (h * 0.72)) ** 2)
        self.vig = np.clip(1.0 - 0.30 * np.clip(dist - 0.55, 0, None) ** 1.4, 0.6, 1.0).astype(np.float32)
        # плитка зерна (переиспользуется со сдвигом)
        self.noise = rng.normal(0, 5.0, (h, w)).astype(np.float32)
        self._n = 0

    def frame(self, t: float) -> Image.Image:
        t = float(np.clip(t, 0.0, 1.0))
        e = t * t * (3 - 2 * t)
        if self.reverse:
            e = 1.0 - e
        z = self.zoom0 + (self.zoom1 - self.zoom0) * e
        cw, ch = self.w * z, self.h * z
        max_x = max(0.0, self.base.size[0] - cw)
        max_y = max(0.0, self.base.size[1] - ch)
        x = max_x * (0.5 + self.dx * (e - 0.5))
        y = max_y * (0.5 + self.dy * (e - 0.5))
        # лёгкое покачивание
        x += math.sin(t * math.tau * 1.3) * 3
        y += math.cos(t * math.tau * 1.1) * 3
        x = float(np.clip(x, 0, max_x))
        y = float(np.clip(y, 0, max_y))
        crop = self.base.crop((int(x), int(y), int(x + cw), int(y + ch))).resize((self.w, self.h), Image.BILINEAR)
        arr = np.asarray(crop, dtype=np.float32)
        n = np.roll(self.noise, (self._n * 7) % self.h, axis=0)
        n = np.roll(n, (self._n * 13) % self.w, axis=1)
        self._n += 1
        arr = arr * self.vig[:, :, None] + n[:, :, None]
        return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB")
