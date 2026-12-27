"""Процедурная музыка DozaAi: синтез фоновых лупов без внешних файлов.

Стили: chill, epic, cyber, lofi, dance. Всё синтезируется через numpy — работает оффлайн.
"""
from __future__ import annotations

import math
from typing import Dict

import numpy as np

SR = 44100

# Ноты -> частоты
def _freq(note: str) -> float:
    table = {
        "C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5,
        "F#": 6, "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11,
    }
    name = note[:-1]
    octave = int(note[-1])
    semis = table[name]
    return 440.0 * (2.0 ** ((semis - 9) / 12.0 + (octave - 4)))

# Типы аккордов: интервалы в полутонах от тоники
_MINOR7 = [0, 3, 7, 10]
_maj7 = [0, 4, 7, 11]
_min = [0, 3, 7]
_maj = [0, 4, 7]
_sus = [0, 5, 7, 10]

STYLES: Dict[str, dict] = {
    "chill": {
        "bpm": 76, "progression": [("A2", _min), ("F2", _maj), ("C3", _maj), ("G2", _maj)],
        "pad": 0.30, "arp": 0.10, "bass": 0.22, "kick": 0.5, "hat": 0.16, "snare": 0.0, "arp_oct": 2,
    },
    "epic": {
        "bpm": 92, "progression": [("C2", _min), ("Ab1", _maj), ("Eb2", _maj), ("Bb1", _maj)],
        "pad": 0.40, "arp": 0.12, "bass": 0.26, "kick": 0.8, "hat": 0.12, "snare": 0.5, "arp_oct": 2,
    },
    "cyber": {
        "bpm": 118, "progression": [("F2", _min), ("Db2", _maj), ("Ab1", _maj), ("Eb2", _maj)],
        "pad": 0.26, "arp": 0.16, "bass": 0.34, "kick": 1.0, "hat": 0.22, "snare": 0.35, "arp_oct": 3,
    },
    "lofi": {
        "bpm": 68, "progression": [("D2", _min), ("G2", _maj), ("A2", _min), ("C3", _maj)],
        "pad": 0.34, "arp": 0.08, "bass": 0.20, "kick": 0.6, "hat": 0.14, "snare": 0.3, "arp_oct": 1,
    },
    "dance": {
        "bpm": 124, "progression": [("A2", _min), ("F2", _maj), ("C3", _maj), ("G2", _maj)],
        "pad": 0.24, "arp": 0.14, "bass": 0.36, "kick": 1.0, "hat": 0.20, "snare": 0.4, "arp_oct": 2,
    },
}

MUSIC_NAMES = {
    "chill": "Чилл",
    "epic": "Эпик",
    "cyber": "Киберпанк",
    "lofi": "Лоуфай",
    "dance": "Танцпол",
    "none": "Без музыки",
}


def _saw(freq: float, t: np.ndarray) -> np.ndarray:
    return 2.0 * ((t * freq) % 1.0) - 1.0


def _square(freq: float, t: np.ndarray) -> np.ndarray:
    return np.sign(_saw(freq, t))


def _lowpass(x: np.ndarray, alpha: float) -> np.ndarray:
    out = np.empty_like(x)
    y = 0.0
    for i in range(len(x)):
        y += alpha * (x[i] - y)
        out[i] = y
    return out


def _kick(n: int, sr: int) -> np.ndarray:
    t = np.arange(n) / sr
    f = 120.0 * np.exp(-t * 22.0) + 42.0
    phase = 2.0 * math.pi * np.cumsum(f) / sr
    env = np.exp(-t * 7.0)
    return np.sin(phase) * env


def _hat(n: int, rng: np.random.Generator, sr: int) -> np.ndarray:
    t = np.arange(n) / sr
    env = np.exp(-t * 90.0)
    noise = rng.standard_normal(n)
    return noise * env * 0.6


def _snare(n: int, rng: np.random.Generator, sr: int) -> np.ndarray:
    t = np.arange(n) / sr
    noise = rng.standard_normal(n)
    env = np.exp(-t * 18.0)
    tone = np.sin(2.0 * math.pi * 190.0 * t) * np.exp(-t * 30.0)
    return (noise * 0.7 + tone * 0.5) * env


def render_music(style: str, seconds: float, seed: int = 7, sr: int = SR) -> np.ndarray:
    """Синтезировать фоновую музыку. Возвращает float32 [-1..1]."""
    cfg = STYLES.get(style)
    if cfg is None or seconds <= 0:
        return np.zeros(int(sr * max(0.1, seconds)), dtype=np.float32)
    total = int(sr * seconds)
    out = np.zeros(total, dtype=np.float32)
    rng = np.random.default_rng(seed)
    beat = 60.0 / cfg["bpm"]
    bar = beat * 4.0
    n_bars = max(1, int(math.ceil(seconds / bar)) + 1)

    for b in range(n_bars):
        start = int(b * bar * sr)
        if start >= total:
            break
        root_note, intervals = cfg["progression"][b % len(cfg["progression"])]
        root = _freq(root_note)
        bar_len = int(bar * sr)
        t = np.arange(bar_len, dtype=float) / sr

        # --- пэд: аккорд двумя октавами, детюнинг, медленная атака
        pad = np.zeros(bar_len, dtype=np.float32)
        for iv in intervals:
            for octv in (1.0, 2.0):
                f = root * (2.0 ** (iv / 12.0)) * octv
                if f > 1200:
                    continue
                for det in (-4.0, 3.0):
                    pad += _saw(f * (1 + det * 1e-4), t) / 8.0
        pad = _lowpass(pad, 0.12)
        attack = int(0.35 * sr)
        release = int(0.7 * sr)
        env = np.ones(bar_len, dtype=np.float32)
        env[:attack] = np.linspace(0, 1, attack)
        env[-release:] = np.linspace(1, 0, release)
        pad *= env * cfg["pad"]

        # --- арпеджио: восьмые, вверх по аккорду
        arp = np.zeros(bar_len, dtype=np.float32)
        step = beat / 2.0
        tones = [root * (2.0 ** (iv / 12.0)) for iv in intervals]
        tones = tones + [x * 2 for x in tones]
        if cfg["arp_oct"] >= 3:
            tones = tones + [x * 2 for x in tones[:len(intervals)]]
        for i in range(int(bar / step)):
            f = tones[i % len(tones)]
            s0 = int(i * step * sr)
            s1 = min(bar_len, s0 + int(0.28 * sr))
            if s0 >= bar_len:
                break
            tt = np.arange(s1 - s0) / sr
            pluck = _square(f, tt) * np.exp(-tt * 14.0)
            arp[s0:s1] += pluck * cfg["arp"]

        # --- бас
        bass = np.zeros(bar_len, dtype=np.float32)
        if style in ("cyber", "dance"):
            for i in range(8):
                s0 = int(i * beat * 0.5 * sr)
                s1 = min(bar_len, s0 + int(beat * 0.4 * sr))
                tt = np.arange(s1 - s0) / sr
                bass[s0:s1] += _saw(root / 2.0, tt) * np.exp(-tt * 6.0) * cfg["bass"]
        else:
            s1 = min(bar_len, int(beat * 1.8 * sr))
            tt = np.arange(s1) / sr
            bass[:s1] += _saw(root / 2.0, tt) * np.exp(-tt * 2.5) * cfg["bass"]

        # --- ударные
        kick_sig = np.zeros(bar_len, dtype=np.float32)
        hat_sig = np.zeros(bar_len, dtype=np.float32)
        snare_sig = np.zeros(bar_len, dtype=np.float32)
        if style == "dance":
            kick_beats = [0, 1, 2, 3]
        elif style == "epic":
            kick_beats = [0, 2]
        elif style == "cyber":
            kick_beats = [0, 1, 2, 3]
        elif style == "lofi":
            kick_beats = [0, 2.5]
        else:
            kick_beats = [0, 2]
        for kb in kick_beats:
            s0 = int(kb * beat * sr)
            s1 = min(bar_len, s0 + int(0.25 * sr))
            if s0 < bar_len:
                k = _kick(s1 - s0, sr)
                kick_sig[s0:s1] += k * cfg["kick"]
        for i in range(8):
            s0 = int((i + 0.5) * beat * 0.5 * sr)
            s1 = min(bar_len, s0 + int(0.06 * sr))
            if s0 < bar_len:
                hat_sig[s0:s1] += _hat(s1 - s0, rng, sr) * cfg["hat"]
        if cfg["snare"] > 0:
            for kb in (1, 3):
                s0 = int(kb * beat * sr)
                s1 = min(bar_len, s0 + int(0.2 * sr))
                if s0 < bar_len:
                    snare_sig[s0:s1] += _snare(s1 - s0, rng, sr) * cfg["snare"]

        # сайдчейн: пэд приседает на бочке
        duck = 1.0 - 0.30 * np.clip(np.abs(kick_sig) * 1.6, 0, 1)
        bar_buf = pad * duck + arp + bass + kick_sig + hat_sig + snare_sig

        end = min(total, start + bar_len)
        out[start:end] += bar_buf[: end - start]

    # мастер: мягкий клиппинг, фейды, нормализация
    out = np.tanh(out * 1.1) * 0.85
    fade_in = min(int(1.5 * sr), total // 3)
    fade_out = min(int(3.0 * sr), total // 3)
    if fade_in > 0:
        out[:fade_in] *= np.linspace(0, 1, fade_in)
    if fade_out > 0:
        out[-fade_out:] *= np.linspace(1, 0, fade_out)
    peak = float(np.max(np.abs(out))) or 1.0
    if peak > 0.95:
        out = out * (0.95 / peak)
    return out.astype(np.float32)
