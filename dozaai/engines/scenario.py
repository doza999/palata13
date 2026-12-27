"""Раскадровка DozaAi: превращаем промпт в сцены.

Два источника:
  1. Локальный генератор (шаблоны + ключевые слова) — мгновенно, оффлайн;
  2. ИИ-сценарист Pollinations (GPT-OSS) — если включён и доступен.
"""
from __future__ import annotations

import json
import math
import random
import re
from typing import Callable, List, Optional, Tuple

from ..model import Scene
from .palettes import element_for_text, style_name

STYLE_EN = {
    "cinema": "cinematic film still, dramatic lighting",
    "cyberpunk": "cyberpunk neon city, rain, cinematic",
    "nature": "lush nature documentary, cinematic",
    "space": "deep space sci-fi, cinematic, highly detailed",
    "anime": "anime key visual, vibrant, cinematic",
    "retro": "retro 80s synthwave, cinematic",
    "minimal": "minimalist abstract art, bold shapes",
    "ocean": "ocean documentary, cinematic",
    "fire": "dramatic fire and embers, cinematic",
    "ice": "icy arctic cinematic, cold light",
}

ELEMENT_EN = {
    "city": "city skyline",
    "mountains": "mountain peaks",
    "forest": "dense forest",
    "sea": "open sea and waves",
    "space": "outer space nebula",
    "desert": "desert dunes",
    "moon": "night sky with moon",
    "sun": "sky with sun and clouds",
    "abstract": "abstract flowing shapes",
    "rain": "rainy atmosphere",
}

SHOTS = [
    "wide establishing shot",
    "aerial drone shot",
    "close-up detail",
    "low angle view",
    "slow tracking shot",
    "panoramic pan",
    "cinematic macro shot",
    "golden hour light",
    "dramatic silhouette",
    "sweeping vista",
]

DEV_TITLES = ["Погружение", "Детали", "Движение", "Нарастание", "Перелом", "Глубина", "Ритм", "Точка притяжения"]
INTRO_TEMPLATES = [
    "Всё начинается здесь: {p}.",
    "Сегодня мы погружаемся в тему — {p}.",
    "Камера стартует, и перед нами разворачивается история: {p}.",
]
DEV_NARR = [
    "Кадр за кадром картина дополняется новыми смыслами.",
    "Свет, ритм и движение ведут нас дальше.",
    "Каждая деталь работает на общее настроение сцены.",
    "Мощный, уверенный визуальный ряд — без лишних слов.",
    "Мы приближаемся к сути происходящего.",
]
CLIMAX_NARR = [
    "Всё сходится в одной точке — напряжение достигает пика.",
    "Момент, которого ждали всю дорогу.",
    "Напряжение на максимуме. Смотрите внимательно.",
]
FINALE_NARR = [
    "Финальный аккорд. Это видео создано бесплатно в DozaAi — попробуйте сами.",
    "Финал. Спасибо за просмотр — генерируйте свои видео в DozaAi.",
    "Точка. Оставьте этот кадр в памяти — и до новых генераций.",
]


def _scene_count(duration: float, per_scene: float) -> int:
    """Число сцен с запасом по сверху; точный хронометраж задаёт fit_durations."""
    n = int(math.ceil(max(0.0, duration) / max(2.0, per_scene)))
    return max(4, min(60, n))


def fit_durations(scenes: List[Scene], duration: float) -> List[Scene]:
    """Распределить сцены так, чтобы их сумма точно равнялась duration (до 0,01 с)."""
    if not scenes:
        return scenes
    total = max(0.01, float(duration))
    units = max(len(scenes), int(round(total * 100)))
    base, remainder = divmod(units, len(scenes))
    for i, scene in enumerate(scenes):
        scene.index = i
        scene.duration = (base + (1 if i < remainder else 0)) / 100.0
    # Устраняем ошибку двоичного float в последней сцене.
    scenes[-1].duration = round(total - sum(s.duration for s in scenes[:-1]), 2)
    return scenes


def local_scenes(prompt: str, style_key: str, duration: float, per_scene: float, seed: int) -> List[Scene]:
    rng = random.Random(seed)
    count = _scene_count(duration, per_scene)
    style_en = STYLE_EN.get(style_key, STYLE_EN["cinema"])
    element = element_for_text(prompt) or "abstract"
    element_en = ELEMENT_EN.get(element, "abstract flowing shapes")
    short = prompt.strip()[:140]

    scenes: List[Scene] = []
    for i in range(count):
        if i == 0:
            title = "Завязка"
            narration = rng.choice(INTRO_TEMPLATES).format(p=short)
        elif i == count - 1:
            title = "Финал"
            narration = rng.choice(FINALE_NARR)
        elif i == max(1, int(count * 0.72)):
            title = "Кульминация"
            narration = rng.choice(CLIMAX_NARR)
        else:
            title = rng.choice(DEV_TITLES)
            narration = rng.choice(DEV_NARR)
        shot = SHOTS[i % len(SHOTS)]
        visual_en = (
            f"{short}, {style_en}, {element_en}, {shot}, "
            "high detail, dramatic lighting, no text, no watermark"
        )
        visual_ru = f"{style_name(style_key)} · {element_en_ru(element)} · {shot_ru(shot)}"
        scenes.append(
            Scene(
                index=i,
                title=title,
                visual_ru=visual_ru,
                visual_en=visual_en,
                narration=narration.strip(),
                duration=round(per_scene, 2),
                seed=seed + i * 7919,
                element=element,
            )
        )
    return fit_durations(scenes, duration)


def element_en_ru(element: str) -> str:
    from .palettes import ELEMENT_NAMES

    return ELEMENT_NAMES.get(element, element)


def shot_ru(shot: str) -> str:
    table = {
        "wide establishing shot": "общий план",
        "aerial drone shot": "вид с дрона",
        "close-up detail": "крупный план",
        "low angle view": "вид снизу",
        "slow tracking shot": "плавный трекинг",
        "panoramic pan": "панорама",
        "cinematic macro shot": "макро",
        "golden hour light": "золотой час",
        "dramatic silhouette": "драматичный силуэт",
        "sweeping vista": "широкий простор",
    }
    return table.get(shot, shot)


def ai_scenes(prompt: str, style_key: str, duration: float, per_scene: float, seed: int,
              client, progress: Optional[Callable[[str], None]] = None) -> List[Scene]:
    """Сценарий от ИИ (Pollinations). При неудаче — исключение, вызывающий берёт локальный."""
    count = _scene_count(duration, per_scene)
    chars = max(60, int(per_scene * 13))
    sys_prompt = (
        "Ты — сценарист коротких ИИ-видео. Отвечаешь строго JSON-массивом, без markdown и пояснений."
    )
    user = (
        f'Тема видео: "{prompt.strip()[:200]}". Стиль картинки: {style_name(style_key)}.\n'
        f"Нужно ровно {count} сцен по ~{per_scene:.0f} секунд (всего ~{duration:.0f} сек).\n"
        'Для каждой сцены: "title" — заголовок (RU, 2-5 слов); '
        '"visual" — описание кадра на английском для генератора изображений (8-20 слов, без текста и логотипов в кадре); '
        f'"narration" — текст диктора (RU, 1-2 предложения, до {chars} символов).\n'
        'Формат ответа: [{"title":"...","visual":"...","narration":"..."}]'
    )
    if progress:
        progress("запрос к ИИ-сценаристу…")
    raw = client.text(user, system=sys_prompt, json_mode=True)
    m = re.search(r"\[.*\]", raw, re.S)
    if not m:
        raise ValueError("ИИ не вернул JSON-массив сцен")
    data = json.loads(m.group(0))
    if not isinstance(data, list) or not data:
        raise ValueError("Пустой сценарий от ИИ")
    if len(data) < min(count, 3) or not all(isinstance(item, dict) for item in data):
        raise ValueError("ИИ вернул неполный или повреждённый сценарий")
    scenes: List[Scene] = []
    for i, item in enumerate(data[:count]):
        title = str(item.get("title", f"Сцена {i + 1}"))[:80]
        visual_en = str(item.get("visual", ""))[:400]
        narration = str(item.get("narration", ""))[:600]
        if not narration:
            narration = f"{title}."
        element = element_for_text(visual_en) or "abstract"
        scenes.append(
            Scene(
                index=i,
                title=title,
                visual_ru=f"{style_name(style_key)} · {element_en_ru(element)} · сцена {i + 1}",
                visual_en=visual_en or f"{style_name(style_key)}, {element_en_ru(element)}, cinematic",
                narration=narration,
                duration=round(per_scene, 2),
                seed=seed + i * 7919,
                element=element,
            )
        )
    return fit_durations(scenes, duration)


def build_scenes(prompt: str, style_key: str, duration: float, per_scene: float, seed: int,
                 use_ai: bool, client=None,
                 progress: Optional[Callable[[str], None]] = None) -> Tuple[List[Scene], str]:
    """Вернуть (сцены, источник). ИИ — если включён и удался, иначе локальные шаблоны."""
    if use_ai and client is not None:
        try:
            scenes = ai_scenes(prompt, style_key, duration, per_scene, seed, client, progress)
            return scenes, "ai"
        except Exception as e:
            if progress:
                progress(f"ИИ-сценарист недоступен ({e}) — включаю локальные шаблоны")
    return local_scenes(prompt, style_key, duration, per_scene, seed), "local"
