#!/usr/bin/env python3
"""Генерация оригинальной иконки DozaAgent без внешних зависимостей."""
from __future__ import annotations

import math
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets"
SIZE = 256
SCALE = 2
N = SIZE * SCALE


def clamp(value: float) -> int:
    return max(0, min(255, int(round(value))))


def mix(a, b, t):
    return tuple(a[i] * (1 - t) + b[i] * t for i in range(3))


class Canvas:
    def __init__(self):
        self.pixels = [[0, 0, 0, 0] for _ in range(N * N)]

    def blend(self, x, y, color, alpha=255):
        if not (0 <= x < N and 0 <= y < N) or alpha <= 0:
            return
        alpha = min(255, alpha)
        p = self.pixels[y * N + x]
        a = alpha / 255
        old_a = p[3] / 255
        new_a = a + old_a * (1 - a)
        if new_a <= 0:
            return
        for i in range(3):
            p[i] = clamp((color[i] * a + p[i] * old_a * (1 - a)) / new_a)
        p[3] = clamp(new_a * 255)

    def rounded(self, box, radius, left, right=None, border=None):
        x0, y0, x1, y1 = [int(v * SCALE) for v in box]
        r = radius * SCALE
        for y in range(max(0, y0), min(N, y1)):
            for x in range(max(0, x0), min(N, x1)):
                dx = max(x0 + r - x, 0, x - (x1 - r - 1))
                dy = max(y0 + r - y, 0, y - (y1 - r - 1))
                distance = math.hypot(dx, dy)
                if distance > r:
                    continue
                t = (x / N + y / N) / 2
                color = mix(left, right or left, t)
                self.blend(x, y, color)
                if border and distance > r - 2 * SCALE:
                    self.blend(x, y, border, 180)

    def circle(self, cx, cy, radius, color, alpha=255):
        cx, cy, radius = cx * SCALE, cy * SCALE, radius * SCALE
        for y in range(max(0, int(cy - radius)), min(N, int(cy + radius) + 1)):
            for x in range(max(0, int(cx - radius)), min(N, int(cx + radius) + 1)):
                if (x - cx) ** 2 + (y - cy) ** 2 <= radius ** 2:
                    self.blend(x, y, color, alpha)

    def line(self, points, color, width, alpha=255):
        points = [(x * SCALE, y * SCALE) for x, y in points]
        radius = width * SCALE / 2
        for (x0, y0), (x1, y1) in zip(points, points[1:]):
            dx, dy = x1 - x0, y1 - y0
            length2 = dx * dx + dy * dy
            for y in range(max(0, int(min(y0, y1) - radius)), min(N, int(max(y0, y1) + radius) + 1)):
                for x in range(max(0, int(min(x0, x1) - radius)), min(N, int(max(x0, x1) + radius) + 1)):
                    if length2:
                        t = max(0, min(1, ((x - x0) * dx + (y - y0) * dy) / length2))
                    else:
                        t = 0
                    distance = math.hypot(x - (x0 + t * dx), y - (y0 + t * dy))
                    if distance <= radius:
                        self.blend(x, y, color, alpha)

    def polygon(self, points, left, right=None):
        points = [(x * SCALE, y * SCALE) for x, y in points]
        min_x = max(0, int(min(x for x, _ in points)))
        max_x = min(N, int(max(x for x, _ in points)) + 1)
        min_y = max(0, int(min(y for _, y in points)))
        max_y = min(N, int(max(y for _, y in points)) + 1)
        for y in range(min_y, max_y):
            for x in range(min_x, max_x):
                inside = False
                j = len(points) - 1
                for i in range(len(points)):
                    xi, yi = points[i]
                    xj, yj = points[j]
                    if ((yi > y) != (yj > y)) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
                        inside = not inside
                    j = i
                if inside:
                    self.blend(x, y, mix(left, right or left, (x / N + y / N) / 2))

    def downsample(self):
        result = []
        for y in range(SIZE):
            for x in range(SIZE):
                values = [0, 0, 0, 0]
                for dy in range(SCALE):
                    for dx in range(SCALE):
                        p = self.pixels[(y * SCALE + dy) * N + x * SCALE + dx]
                        for i in range(4):
                            values[i] += p[i]
                result.append([round(v / (SCALE * SCALE)) for v in values])
        return result


def png_bytes(pixels, size=SIZE):
    raw = bytearray()
    for y in range(size):
        raw.append(0)
        for x in range(size):
            raw.extend(pixels[y * size + x])

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)

    return (b"\x89PNG\r\n\x1a\n" +
            chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0)) +
            chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b""))


def resized(pixels, size):
    result = []
    for y in range(size):
        for x in range(size):
            sx = min(SIZE - 1, x * SIZE // size)
            sy = min(SIZE - 1, y * SIZE // size)
            result.append(pixels[sy * SIZE + sx][:])
    return result


def make_icon():
    c = Canvas()
    dark = (13, 20, 38)
    c.rounded((5, 5, 251, 251), 62, (23, 33, 59), (9, 14, 29), (51, 65, 85))
    # Мягкое свечение за знаком.
    for radius in range(104, 20, -4):
        alpha = int(2 + (104 - radius) * 0.25)
        c.circle(128, 128, radius, (139, 92, 246), alpha)
    # Две орбиты с мягким свечением.
    for width, alpha, color in [(15, 35, (139, 92, 246)), (7, 255, (34, 211, 238))]:
        points = []
        for i in range(81):
            angle = math.radians(-155 + i * 250 / 80)
            x = 128 + 91 * math.cos(angle)
            y = 128 + 55 * math.sin(angle)
            points.append((x, y))
        c.line(points, color, width, alpha)
    points = []
    for i in range(70):
        angle = math.radians(20 + i * 250 / 69)
        points.append((128 + 86 * math.cos(angle), 128 + 70 * math.sin(angle)))
    c.line(points, (34, 211, 238), 3, 150)
    # Буква А — знак Алины.
    c.polygon([(128, 62), (174, 184), (151, 184), (143, 158),
               (108, 158), (99, 184), (76, 184)], (34, 211, 238), (244, 114, 182))
    c.polygon([(116, 137), (140, 137), (128, 105)], (15, 23, 43))
    c.circle(211, 139, 10, (244, 114, 182))
    c.circle(39, 113, 7, (34, 211, 238))
    c.line([(91, 207), (165, 207)], (139, 92, 246), 5, 180)
    return c.downsample()


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    pixels = make_icon()
    (OUT / "doza-agent.png").write_bytes(png_bytes(pixels))
    images = [(size, png_bytes(resized(pixels, size), size)) for size in (256, 128, 64, 48, 32, 16)]
    header = struct.pack("<HHH", 0, 1, len(images))
    offset = 6 + 16 * len(images)
    entries = []
    payload = []
    for size, data in images:
        entries.append(struct.pack("<BBBBHHII", size if size < 256 else 0,
                                   size if size < 256 else 0, 0, 0, 1, 32, len(data), offset))
        payload.append(data)
        offset += len(data)
    (OUT / "doza-agent.ico").write_bytes(header + b"".join(entries) + b"".join(payload))
    print(f"Созданы {OUT / 'doza-agent.png'} и {OUT / 'doza-agent.ico'}")


if __name__ == "__main__":
    main()
