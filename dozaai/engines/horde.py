"""Stable Horde (AI-Horde) — бесплатная распределённая генерация картинок без ключа."""
from __future__ import annotations

import base64
import time
from typing import Optional

import requests
from PIL import Image
import io


class HordeError(Exception):
    pass


class Horde:
    """Клиент AI-Horde: POST /api/v2/generate/async + polling /status/{id}.

    Анонимный доступ с apikey=0000000000. Очередь может занимать от нескольких
    секунд до минут — это нормально для бесплатного комьюнити-кластера.
    """

    def __init__(self, api_key: str = "0000000000", session: Optional[requests.Session] = None) -> None:
        self.api_key = (api_key or "0000000000").strip()
        self.s = session or requests.Session()
        self.s.headers.update({"User-Agent": "DozaAi/1.0", "apikey": self.api_key})

    def image(self, prompt: str, width: int = 1024, height: int = 576, seed: Optional[int] = None,
              steps: int = 25, timeout: float = 420, poll: float = 4.0,
              progress=None) -> bytes:
        payload = {
            "prompt": prompt,
            "params": {
                "width": int(width),
                "height": int(height),
                "steps": int(steps),
                "cfg_scale": 7.0,
                "karras": True,
                "n": 1,
            },
            "nsfw": False,
        }
        if seed is not None:
            payload["params"]["seed"] = int(seed)
        try:
            r = self.s.post("https://aihorde.net/api/v2/generate/async", json=payload, timeout=60)
        except requests.RequestException as e:
            raise HordeError(f"Нет соединения с AI-Horde: {e}")
        # Async API штатно отвечает 202 Accepted; некоторые прокси — 200 OK.
        if r.status_code not in (200, 202):
            raise HordeError(f"AI-Horde: HTTP {r.status_code}: {r.text[:200]}")
        try:
            data = r.json()
        except ValueError as e:
            raise HordeError("AI-Horde вернул повреждённый JSON") from e
        job_id = data.get("id")
        if not job_id:
            raise HordeError(f"AI-Horde не принял задачу: {data}")
        if data.get("is_possible") is False:
            raise HordeError("AI-Horde: задача невозможна на текущих воркерах (попробуйте меньше разрешение)")

        deadline = time.time() + timeout
        while time.time() < deadline:
            try:
                st = self.s.get(f"https://aihorde.net/api/v2/generate/status/{job_id}", timeout=30)
            except requests.RequestException:
                time.sleep(poll)
                continue
            if st.status_code != 200:
                time.sleep(poll)
                continue
            info = st.json()
            if progress:
                try:
                    progress(info.get("wait_time", 0))
                except Exception:
                    pass
            if info.get("faulted"):
                raise HordeError("AI-Horde: воркер упал при генерации")
            if info.get("done"):
                generations = info.get("generations") or []
                if not generations:
                    raise HordeError("AI-Horde: пустой результат")
                img_data = generations[0].get("img")
                if not img_data:
                    raise HordeError("AI-Horde: нет изображения в ответе")
                try:
                    if str(img_data).startswith(("http://", "https://")):
                        ir = self.s.get(str(img_data), timeout=60)
                        ir.raise_for_status()
                        raw = ir.content
                    else:
                        encoded = str(img_data)
                        if encoded.startswith("data:") and "," in encoded:
                            encoded = encoded.split(",", 1)[1]
                        encoded += "=" * (-len(encoded) % 4)
                        raw = base64.b64decode(encoded, validate=True)
                    # Приводим к JPEG для единообразия и проверяем, что это действительно изображение.
                    img = Image.open(io.BytesIO(raw)).convert("RGB")
                    img.load()
                except Exception as e:
                    raise HordeError(f"AI-Horde: повреждённый ответ с изображением: {e}") from e
                buf = io.BytesIO()
                img.save(buf, format="JPEG", quality=90)
                return buf.getvalue()
            time.sleep(poll)
        raise HordeError("AI-Horde: истекло время ожидания очереди")
