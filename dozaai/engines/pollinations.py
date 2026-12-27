"""Pollinations.AI — бесплатный ИИ (картинки + текст) без ключа, с опциональным ключом пользователя."""
from __future__ import annotations

import io
import time
from typing import Optional
from urllib.parse import quote

import requests
from PIL import Image


class PollinationsError(Exception):
    def __init__(self, message: str, retry_after: float = 0.0) -> None:
        super().__init__(message)
        self.retry_after = retry_after


class Pollinations:
    """Клиент Classic API: https://image.pollinations.ai и https://text.pollinations.ai

    Анонимно: 1 картинка / 45 сек, 1 текст / 30 сек (лимиты на IP).
    Со своим ключом (enter.pollinations.ai) лимиты кратно выше.
    """

    def __init__(self, api_key: str = "", session: Optional[requests.Session] = None) -> None:
        self.api_key = (api_key or "").strip()
        self.s = session or requests.Session()
        self.s.headers.update({"User-Agent": "DozaAi/1.0 (+https://t.me/TheAmnesty)"})
        if self.api_key:
            self.s.headers["Authorization"] = f"Bearer {self.api_key}"
        self._last_image = 0.0
        self._last_text = 0.0

    # ------------------------------------------------------------------
    def _throttle(self, kind: str) -> None:
        interval = 5.0 if self.api_key else (45.0 if kind == "image" else 30.0)
        last = self._last_image if kind == "image" else self._last_text
        wait = interval - (time.time() - last)
        if wait > 0:
            time.sleep(wait)
        if kind == "image":
            self._last_image = time.time()
        else:
            self._last_text = time.time()

    def _handle(self, resp: requests.Response, kind: str) -> None:
        if resp.status_code == 200:
            return
        if resp.status_code == 402:
            ra = resp.headers.get("Retry-After", "")
            try:
                retry = float(ra)
            except Exception:
                retry = 45.0 if kind == "image" else 30.0
            raise PollinationsError(
                "Бесплатный лимит Pollinations исчерпан (402). Подождите или укажите свой ключ в настройках.",
                retry_after=retry,
            )
        raise PollinationsError(f"Pollinations вернул HTTP {resp.status_code}: {resp.text[:200]}")

    # ------------------------------------------------------------------
    def text(self, prompt: str, system: str = "", json_mode: bool = False, timeout: float = 120) -> str:
        self._throttle("text")
        params = {}
        if system:
            params["system"] = system
        if json_mode:
            params["json"] = "true"
        url = f"https://text.pollinations.ai/{quote(prompt)}"
        try:
            r = self.s.get(url, params=params, timeout=timeout)
        except requests.RequestException as e:
            raise PollinationsError(f"Нет соединения с Pollinations: {e}")
        self._handle(r, "text")
        return r.text

    def image(self, prompt: str, width: int = 768, height: int = 432, seed: Optional[int] = None,
              model: str = "flux", timeout: float = 300) -> bytes:
        self._throttle("image")
        params = {"width": int(width), "height": int(height), "model": model, "nologo": "true"}
        if seed is not None:
            params["seed"] = int(seed)
        url = f"https://image.pollinations.ai/prompt/{quote(prompt)}"
        try:
            r = self.s.get(url, params=params, timeout=timeout)
        except requests.RequestException as e:
            raise PollinationsError(f"Нет соединения с Pollinations: {e}")
        self._handle(r, "image")
        content = r.content
        if not content:
            raise PollinationsError("Pollinations вернул пустой ответ (возможно, лимит или фильтр)")
        try:
            with Image.open(io.BytesIO(content)) as img:
                img.verify()
        except Exception as e:
            raise PollinationsError(
                f"Pollinations вернул не изображение (HTTP {r.status_code}, {r.headers.get('Content-Type', 'нет типа')}): {e}"
            ) from e
        return content
