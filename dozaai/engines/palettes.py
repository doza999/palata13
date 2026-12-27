"""Палитры и стили DozaAi: темы картинки, ключевые слова, элементы сцены."""
from __future__ import annotations

from typing import Dict, List, Tuple

RGB = Tuple[int, int, int]

# Каждый стиль: тёмные -> светлые остановки градиента + акцент + элемент по умолчанию
STYLES: Dict[str, dict] = {
    "cinema": {
        "name": "Кино",
        "stops": [(10, 24, 40), (16, 74, 96), (232, 98, 44), (242, 160, 61), (247, 217, 160)],
        "accent": (242, 160, 61),
        "element": "city",
    },
    "cyberpunk": {
        "name": "Киберпанк",
        "stops": [(16, 4, 34), (45, 10, 84), (150, 20, 120), (255, 46, 136), (0, 229, 255)],
        "accent": (0, 229, 255),
        "element": "city",
    },
    "nature": {
        "name": "Природа",
        "stops": [(8, 38, 26), (22, 78, 52), (74, 133, 84), (163, 201, 120), (233, 245, 219)],
        "accent": (163, 201, 120),
        "element": "forest",
    },
    "space": {
        "name": "Космос",
        "stops": [(3, 3, 12), (16, 16, 46), (44, 44, 110), (120, 70, 180), (255, 190, 240)],
        "accent": (180, 140, 255),
        "element": "space",
    },
    "anime": {
        "name": "Аниме",
        "stops": [(30, 32, 58), (120, 30, 80), (255, 112, 166), (255, 214, 112), (112, 214, 255)],
        "accent": (255, 112, 166),
        "element": "sea",
    },
    "retro": {
        "name": "Ретро",
        "stops": [(32, 16, 36), (96, 32, 66), (190, 66, 88), (244, 162, 89), (247, 225, 215)],
        "accent": (244, 162, 89),
        "element": "sun",
    },
    "minimal": {
        "name": "Минимализм",
        "stops": [(12, 12, 12), (26, 26, 24), (60, 58, 48), (255, 214, 10), (255, 233, 122)],
        "accent": (255, 214, 10),
        "element": "abstract",
    },
    "ocean": {
        "name": "Океан",
        "stops": [(0, 14, 22), (0, 60, 84), (10, 120, 130), (120, 190, 170), (233, 216, 166)],
        "accent": (120, 214, 220),
        "element": "sea",
    },
    "fire": {
        "name": "Огонь",
        "stops": [(20, 6, 0), (80, 20, 8), (190, 60, 16), (240, 140, 30), (254, 230, 180)],
        "accent": (250, 160, 40),
        "element": "sun",
    },
    "ice": {
        "name": "Лёд",
        "stops": [(8, 12, 30), (20, 40, 80), (50, 110, 170), (140, 200, 240), (240, 250, 255)],
        "accent": (160, 215, 255),
        "element": "mountains",
    },
}

STYLE_ORDER = ["cinema", "cyberpunk", "nature", "space", "anime", "retro", "minimal", "ocean", "fire", "ice"]

# Ключевые слова -> (элемент, сдвиг палитры к другому стилю)
KEYWORD_ELEMENTS: List[Tuple[List[str], str]] = [
    (["город", "city", "мегаполис", "улиц", "street", "небоскрёб", "skyscraper", "дом", "здани", "двор", "проспект", "трафик"], "city"),
    (["гор", "mountain", "альп", "вершин", "скал"], "mountains"),
    (["лес", "forest", "дерев", "tree", "сосн", "елк", "джунгл", "парк"], "forest"),
    (["мор", "sea", "океан", "ocean", "пляж", "beach", "волн", "берег", "корабл", "яхт"], "sea"),
    (["космос", "space", "звёзд", "звезд", "star", "галактик", "planet", "планет", "орбит", "туманност"], "space"),
    (["пустын", "desert", "дюн", "кактус", "сахар", "песок"], "desert"),
    (["ночь", "night", "луна", "moon", "полумесяц"], "moon"),
    (["рассвет", "закат", "sunset", "sunrise", "солнц", "sun", "небо", "облак", "cloud"], "sun"),
    (["абстракт", "abstract", "неон", "neon", "узор", "паттерн", "геометри"], "abstract"),
    (["дождь", "rain", "ливень", "туман", "fog", "снег", "snow", "зима", "winter"], "rain"),
]

ELEMENT_NAMES = {
    "city": "город",
    "mountains": "горы",
    "forest": "лес",
    "sea": "море",
    "space": "космос",
    "desert": "пустыня",
    "moon": "луна",
    "sun": "солнце",
    "abstract": "абстракция",
    "rain": "дождь",
}


def style_name(key: str) -> str:
    return STYLES.get(key, STYLES["cinema"])["name"]


def element_for_text(text: str) -> str:
    t = (text or "").lower()
    for keys, element in KEYWORD_ELEMENTS:
        for k in keys:
            if k in t:
                return element
    return ""


def palette_for(style_key: str, text: str = "") -> dict:
    """Собрать палитру сцены: базовый стиль + влияние ключевых слов промпта."""
    base = STYLES.get(style_key, STYLES["cinema"])
    element = base["element"]
    stops = list(base["stops"])
    accent = base["accent"]
    t = (text or "").lower()
    kw_element = element_for_text(t)
    if kw_element:
        element = kw_element
        # акцент под элемент
        accent_by_element = {
            "city": (255, 190, 90),
            "mountains": (190, 215, 255),
            "forest": (150, 220, 130),
            "sea": (110, 220, 230),
            "space": (200, 150, 255),
            "desert": (250, 200, 110),
            "moon": (230, 230, 255),
            "sun": (255, 210, 100),
            "abstract": (255, 214, 10),
            "rain": (150, 180, 220),
        }
        accent = accent_by_element.get(element, accent)
    return {"name": base["name"], "stops": stops, "accent": accent, "element": element}


def hex_to_rgb(h: str) -> RGB:
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def rgb_to_hex(c: RGB) -> str:
    return "#{:02x}{:02x}{:02x}".format(*[max(0, min(255, int(x))) for x in c])
