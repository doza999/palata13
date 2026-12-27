"""Утилиты DozaAi: пути, ресурсы, ffmpeg, форматирование."""
from __future__ import annotations

import hashlib
import os
import sys
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parent.parent


def is_frozen() -> bool:
    return getattr(sys, "frozen", False) or hasattr(sys, "_MEIPASS")


def base_dir() -> Path:
    if is_frozen():
        return Path(getattr(sys, "_MEIPASS", PROJECT_ROOT))
    return PROJECT_ROOT


def resource_path(rel: str | Path) -> Path:
    return base_dir() / rel


def app_data_dir() -> Path:
    if sys.platform == "win32":
        base = os.environ.get("APPDATA") or str(Path.home() / "AppData" / "Roaming")
    elif sys.platform == "darwin":
        base = str(Path.home() / "Library" / "Application Support")
    else:
        base = os.environ.get("XDG_CONFIG_HOME") or str(Path.home() / ".config")
    path = Path(base) / "DozaAi"
    path.mkdir(parents=True, exist_ok=True)
    return path


def projects_dir() -> Path:
    d = app_data_dir() / "projects"
    d.mkdir(parents=True, exist_ok=True)
    return d


def ensure_dir(path: str | Path) -> Path:
    p = Path(path)
    p.mkdir(parents=True, exist_ok=True)
    return p


def hash_seed(text: str) -> int:
    return int.from_bytes(hashlib.md5(text.encode("utf-8", "ignore")).digest()[:4], "little")


def ffmpeg_exe() -> str:
    """Путь к ffmpeg: переменная окружения -> встроенный в exe -> imageio-ffmpeg -> PATH."""
    env = os.environ.get("DOZA_FFMPEG", "")
    if env and Path(env).exists():
        return env
    if is_frozen():
        name = "ffmpeg.exe" if sys.platform == "win32" else "ffmpeg"
        cand = base_dir() / name
        if cand.exists():
            return str(cand)
        for sub in ("bin", "assets", "imageio_ffmpeg"):
            cand = base_dir() / sub / name
            if cand.exists():
                return str(cand)
        bundled_dir = base_dir() / "imageio_ffmpeg" / "binaries"
        if bundled_dir.exists():
            for cand in sorted(bundled_dir.glob("ffmpeg*")):
                if cand.is_file():
                    if sys.platform != "win32":
                        try:
                            cand.chmod(cand.stat().st_mode | 0o111)
                        except OSError:
                            pass
                    return str(cand)
    try:
        import imageio_ffmpeg

        return imageio_ffmpeg.get_ffmpeg_exe()
    except Exception:
        return "ffmpeg"


def human_duration(seconds: float) -> str:
    s = max(0, int(round(seconds)))
    m, sec = divmod(s, 60)
    if m >= 60:
        h, m = divmod(m, 60)
        return f"{h} ч {m} мин"
    if m > 0:
        return f"{m} мин {sec} с"
    return f"{sec} с"


def fmt_time(seconds: float) -> str:
    s = max(0, int(round(seconds)))
    m, sec = divmod(s, 60)
    return f"{m:02d}:{sec:02d}"


def safe_filename(text: str, max_len: int = 60) -> str:
    keep = set("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-.абвгдеёжзийклмнопрстуфхцчшщъыьэюяАБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ")
    out = []
    for ch in text.strip():
        out.append(ch if ch in keep else "_")
    name = "".join(out).strip("_")
    name = name[:max_len].strip("_")
    return name or "video"


def clamp(value: float, lo: float, hi: float) -> float:
    return max(lo, min(hi, value))


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def ease_in_out(t: float) -> float:
    return t * t * (3.0 - 2.0 * t)
