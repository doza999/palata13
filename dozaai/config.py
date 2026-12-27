"""Настройки DozaAi (JSON в каталоге приложения)."""
from __future__ import annotations

import json
from dataclasses import dataclass, asdict

from .util import app_data_dir, ensure_dir

SETTINGS_FILE = "settings.json"
HISTORY_FILE = "history.json"


@dataclass
class Settings:
    output_dir: str = ""
    resolution: str = "1280x720"
    fps: int = 24
    image_engine: str = "local"          # local | pollinations | horde
    use_ai_scenario: bool = True
    pollinations_key: str = ""
    voice_id: str = "ru-RU-DmitryNeural"
    voice_label: str = "Дмитрий — мужской"
    voice_rate: float = 1.0
    music_style: str = "chill"
    music_volume: float = 0.45
    narration_volume: float = 1.0
    sound_enabled: bool = True
    hover_sound: bool = False
    hover_scale: bool = True
    last_prompt: str = ""
    last_style: str = "cinema"
    last_engine: str = "local"
    duration: float = 90.0
    per_scene: float = 7.0
    auto_check_updates: bool = False

    def to_dict(self) -> dict:
        return asdict(self)

    @staticmethod
    def from_dict(d: dict) -> "Settings":
        fields = Settings.__dataclass_fields__
        return Settings(**{k: v for k, v in d.items() if k in fields})

    def save(self) -> None:
        path = app_data_dir() / SETTINGS_FILE
        _atomic_json(path, self.to_dict())

    @staticmethod
    def load() -> "Settings":
        path = app_data_dir() / SETTINGS_FILE
        settings = Settings()
        if path.exists():
            try:
                raw = json.loads(path.read_text(encoding="utf-8"))
                if isinstance(raw, dict):
                    settings = Settings.from_dict(raw)
            except (OSError, ValueError, TypeError):
                pass
        if not settings.output_dir:
            settings.output_dir = str(ensure_dir(app_data_dir() / "videos"))
        # Защита от повреждённых или отредактированных вручную значений.
        try:
            settings.fps = int(settings.fps)
        except (TypeError, ValueError):
            settings.fps = 24
        if settings.fps not in (24, 30):
            settings.fps = 24
        if settings.resolution not in ("1280x720", "1920x1080"):
            settings.resolution = "1280x720"
        settings.duration = _clamped_float(settings.duration, 90.0, 30.0, 600.0)
        settings.per_scene = _clamped_float(settings.per_scene, 7.0, 4.0, 12.0)
        settings.music_volume = _clamped_float(settings.music_volume, 0.45, 0.0, 1.0)
        settings.narration_volume = _clamped_float(settings.narration_volume, 1.0, 0.0, 1.5)
        settings.voice_rate = _clamped_float(settings.voice_rate, 1.0, 0.6, 1.6)
        return settings


def _clamped_float(value, default: float, lo: float, hi: float) -> float:
    try:
        return min(hi, max(lo, float(value)))
    except (TypeError, ValueError):
        return default


def _atomic_json(path, data: dict | list) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_name(path.name + ".tmp")
    temporary.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
    temporary.replace(path)


def load_history() -> list:
    path = app_data_dir() / HISTORY_FILE
    if path.exists():
        try:
            data = json.loads(path.read_text(encoding="utf-8"))
            return [item for item in data if isinstance(item, dict)] if isinstance(data, list) else []
        except (OSError, ValueError, TypeError):
            return []
    return []


def save_history(items: list) -> None:
    path = app_data_dir() / HISTORY_FILE
    _atomic_json(path, items[-40:])


def add_history(item: dict) -> None:
    items = load_history()
    items.append(item)
    save_history(items)
