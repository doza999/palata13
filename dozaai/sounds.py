"""Звуковые эффекты интерфейса DozaAi (клик, наведение, успех, ошибка, старт)."""
from __future__ import annotations

import sys
from pathlib import Path
from typing import Optional

from .util import resource_path

SOUND_FILES = {
    "click": "assets/sounds/click.wav",
    "hover": "assets/sounds/hover.wav",
    "success": "assets/sounds/success.wav",
    "error": "assets/sounds/error.wav",
    "start": "assets/sounds/start.wav",
}


class SoundManager:
    _instance: Optional["SoundManager"] = None

    def __init__(self) -> None:
        self.enabled = True
        self.hover_enabled = False
        self._players = {}
        self._qt_sound = None
        self._init_backend()

    @staticmethod
    def instance() -> "SoundManager":
        if SoundManager._instance is None:
            SoundManager._instance = SoundManager()
        return SoundManager._instance

    def _init_backend(self) -> None:
        # Приоритет: winsound (Windows, без зависимостей) -> QSoundEffect -> тишина
        self.backend = "none"
        if sys.platform == "win32":
            try:
                import winsound  # noqa: F401

                self.backend = "winsound"
                return
            except Exception:
                pass
        try:
            from PySide6.QtMultimedia import QSoundEffect
            from PySide6.QtCore import QUrl

            self._qt_sound = QSoundEffect
            self._qt_url = QUrl
            self.backend = "qtsound"
        except Exception:
            self.backend = "none"

    def _file_for(self, name: str) -> Optional[Path]:
        rel = SOUND_FILES.get(name)
        if not rel:
            return None
        p = resource_path(rel)
        return p if p.exists() else None

    def play(self, name: str) -> None:
        if not self.enabled:
            return
        if name == "hover" and not self.hover_enabled:
            return
        path = self._file_for(name)
        if path is None:
            return
        try:
            if self.backend == "winsound":
                import winsound

                winsound.PlaySound(str(path), winsound.SND_ASYNC | winsound.SND_FILENAME)
            elif self.backend == "qtsound":
                key = str(path)
                eff = self._players.get(key)
                if eff is None:
                    eff = self._qt_sound()
                    eff.setSource(self._qt_url.fromLocalFile(key))
                    eff.setVolume(0.6)
                    self._players[key] = eff
                eff.play()
        except Exception:
            pass

    def click(self) -> None:
        self.play("click")

    def hover(self) -> None:
        self.play("hover")

    def success(self) -> None:
        self.play("success")

    def error(self) -> None:
        self.play("error")

    def start(self) -> None:
        self.play("start")


def play(name: str) -> None:
    SoundManager.instance().play(name)
