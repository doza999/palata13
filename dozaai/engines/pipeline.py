"""QThread-обёртка конвейера DozaAi для безопасного вызова из интерфейса."""
from __future__ import annotations

import threading
import traceback

from PySide6.QtCore import QThread, Signal

from ..config import Settings
from ..model import VideoSpec
from .generator import GenerationCancelled, generate_video

# Обратная совместимость для кода, импортировавшего отрисовку из pipeline.
from .generator import get_font, make_end_card, overlay_frame  # noqa: F401


class PipelineWorker(QThread):
    progress = Signal(str, int, str)  # этап, процент, сообщение
    log = Signal(str)
    done = Signal(str)                # путь к готовому MP4
    failed = Signal(str)

    def __init__(self, spec: VideoSpec, settings: Settings, parent=None) -> None:
        super().__init__(parent)
        self.spec = spec
        self.settings = settings
        self._cancel_event = threading.Event()

    def cancel(self) -> None:
        self._cancel_event.set()

    def run(self) -> None:
        try:
            output = generate_video(
                self.spec,
                progress=self.progress.emit,
                log=self.log.emit,
                cancel_check=self._cancel_event.is_set,
            )
        except GenerationCancelled:
            self.log.emit("Генерация отменена пользователем")
            self.failed.emit("Отменено пользователем")
        except Exception as error:
            message = f"{type(error).__name__}: {error}"
            self.log.emit("❌ " + message)
            self.log.emit(traceback.format_exc(limit=5))
            self.failed.emit(message)
        else:
            self.done.emit(output)
