"""Модели данных DozaAi: сцены, спецификация видео, проект."""
from __future__ import annotations

from dataclasses import dataclass, field, asdict
from typing import List


@dataclass
class Scene:
    index: int = 0
    title: str = ""            # заголовок сцены (RU)
    visual_ru: str = ""        # описание кадра (RU)
    visual_en: str = ""        # описание кадра для ИИ (EN)
    narration: str = ""        # текст озвучки (RU)
    duration: float = 7.0      # секунды
    seed: int = 0
    element: str = "abstract"  # тип графического элемента для локального движка

    def to_dict(self) -> dict:
        return asdict(self)

    @staticmethod
    def from_dict(d: dict) -> "Scene":
        return Scene(**{k: v for k, v in d.items() if k in Scene.__dataclass_fields__})


@dataclass
class VideoSpec:
    prompt: str = ""
    style: str = "cinema"
    width: int = 1280
    height: int = 720
    fps: int = 24
    duration: float = 60.0          # суммарная длительность, сек
    per_scene: float = 7.0          # длительность одной сцены
    seed: int = 0
    use_ai_scenario: bool = True    # пробовать ИИ (Pollinations) для сценария
    lock_scenes: bool = False       # использовать готовый список scenes
    scenes: List[Scene] = field(default_factory=list)

    # аудио
    voice_id: str = "ru-RU-DmitryNeural"
    voice_label: str = "Дмитрий"
    voice_rate: float = 1.0
    music_style: str = "chill"
    music_volume: float = 0.45
    narration_volume: float = 1.0

    # картинки
    image_engine: str = "local"     # local | pollinations | horde
    pollinations_key: str = ""

    # прочее
    project_name: str = ""
    output_dir: str = ""
    watermark: bool = True
    scene_fx: bool = True           # Ken Burns / зерно / виньетка

    def to_dict(self) -> dict:
        d = asdict(self)
        return d

    @staticmethod
    def from_dict(d: dict) -> "VideoSpec":
        scenes = [Scene.from_dict(s) for s in d.get("scenes", [])]
        fields = VideoSpec.__dataclass_fields__
        return VideoSpec(scenes=scenes, **{k: v for k, v in d.items() if k in fields and k != "scenes"})


@dataclass
class HistoryItem:
    name: str
    path: str
    ts: float
    duration: float
    prompt: str

    def to_dict(self) -> dict:
        return asdict(self)

    @staticmethod
    def from_dict(d: dict) -> "HistoryItem":
        return HistoryItem(**{k: v for k, v in d.items() if k in HistoryItem.__dataclass_fields__})
