"""Синтез речи DozaAi: Edge-TTS (бесплатно, онлайн) + офлайн-запасной вариант (pyttsx3)."""
from __future__ import annotations

import asyncio
import time
from pathlib import Path
from typing import List, Tuple

RU_VOICES: List[Tuple[str, str]] = [
    ("ru-RU-DmitryNeural", "Дмитрий — мужской"),
    ("ru-RU-SvetlanaNeural", "Светлана — женский"),
]

_voice_cache: dict = {"ts": 0.0, "voices": None}
_CACHE_TTL = 300.0


class TTSError(Exception):
    pass


class TTSEngine:
    def __init__(self) -> None:
        self.backend = "edge"  # edge | offline

    # ------------------------------------------------------------------
    def list_voices(self) -> List[Tuple[str, str]]:
        """Список голосов: (id, подпись). Онлайн-русские + офлайн-голоса системы."""
        now = time.time()
        if _voice_cache["voices"] and now - _voice_cache["ts"] < _CACHE_TTL:
            return list(_voice_cache["voices"])
        voices: List[Tuple[str, str]] = []
        try:
            import edge_tts  # noqa: F401

            try:
                vs = asyncio.run(edge_tts.list_voices())
                for v in vs:
                    loc = str(v.get("Locale", ""))
                    if loc.lower().startswith("ru"):
                        name = v.get("ShortName", "")
                        gender = {"Female": "женский", "Male": "мужской"}.get(
                            str(v.get("Gender", "")), str(v.get("Gender", ""))
                        )
                        voices.append((name, f"{gender} · {name}"))
            except Exception:
                pass
        except Exception:
            pass
        if not voices:
            voices = list(RU_VOICES)
        # офлайн-голоса Windows
        try:
            import pyttsx3

            eng = pyttsx3.init()
            for v in eng.getProperty("voices") or []:
                name = str(getattr(v, "name", "") or "")
                langs = getattr(v, "languages", None) or []
                lang = str(langs[0]) if langs else ""
                if "ru" in lang.lower() or "russian" in name.lower() or "рус" in name.lower():
                    voices.append((f"offline:{v.id}", f"Офлайн · {name}"))
            try:
                eng.stop()
            except Exception:
                pass
        except Exception:
            pass
        _voice_cache["ts"] = now
        _voice_cache["voices"] = list(voices)
        return list(voices)

    # ------------------------------------------------------------------
    def synth(self, text: str, out_path: Path, voice_id: str, rate: float = 1.0) -> Path:
        text = (text or "").strip()
        if not text:
            raise TTSError("Пустой текст для озвучки")
        out_path = Path(out_path)
        out_path.parent.mkdir(parents=True, exist_ok=True)

        if voice_id.startswith("offline:"):
            return self._synth_offline(text, out_path, voice_id, rate)
        try:
            return self._synth_edge(text, out_path, voice_id, rate)
        except Exception as e:
            # Удаляем возможный частичный MP3 и пробуем системный офлайн-голос.
            try:
                out_path.unlink(missing_ok=True)
            except OSError:
                pass
            try:
                return self._synth_offline(text, out_path, "offline:", rate)
            except Exception as offline_error:
                raise TTSError(f"Edge-TTS недоступен: {e}; офлайн-голос: {offline_error}") from e

    def _synth_edge(self, text: str, out_path: Path, voice_id: str, rate: float) -> Path:
        import edge_tts

        pct = int(round((rate - 1.0) * 100))
        rate_str = f"{pct:+d}%"

        async def _run() -> None:
            comm = edge_tts.Communicate(text, voice_id, rate=rate_str)
            await comm.save(str(out_path))

        asyncio.run(_run())
        if not out_path.exists() or out_path.stat().st_size < 100:
            raise TTSError("Edge-TTS не вернул аудио")
        return out_path

    def _synth_offline(self, text: str, out_path: Path, voice_id: str, rate: float) -> Path:
        import pyttsx3

        # pyttsx3 сохраняет WAV независимо от исходного суффикса.
        out_path = Path(out_path)
        if out_path.suffix.lower() != ".wav":
            out_path = out_path.with_suffix(".wav")
        out_path.parent.mkdir(parents=True, exist_ok=True)
        eng = pyttsx3.init()
        try:
            if voice_id.startswith("offline:"):
                vid = voice_id.split(":", 1)[1]
                if vid:
                    eng.setProperty("voice", vid)
            eng.setProperty("rate", int(175 * max(0.5, min(2.0, rate))))
            eng.save_to_file(text, str(out_path))
            eng.runAndWait()
        finally:
            try:
                eng.stop()
            except Exception:
                pass
        if not out_path.exists() or out_path.stat().st_size < 100:
            raise TTSError("Офлайн-синтез речи недоступен (нет русского голоса в системе)")
        return out_path
