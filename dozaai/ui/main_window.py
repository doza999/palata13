"""Главное окно DozaAi: навигация, страницы и управление генерацией."""
from __future__ import annotations

import copy
from typing import Callable, Optional

from PySide6.QtCore import QThread, QTimer, Signal
from PySide6.QtGui import QIcon, QPixmap
from PySide6.QtWidgets import (
    QButtonGroup,
    QFrame,
    QHBoxLayout,
    QLabel,
    QMainWindow,
    QMessageBox,
    QStackedWidget,
    QVBoxLayout,
    QWidget,
)

from .. import __author__, __telegram__, __version__
from ..config import Settings
from ..engines.pipeline import PipelineWorker
from ..engines.pollinations import Pollinations
from ..engines.scenario import build_scenes
from ..engines.tts import RU_VOICES, TTSEngine, _voice_cache
from ..model import Scene, VideoSpec
from ..sounds import SoundManager
from ..util import resource_path
from . import widgets as W
from .pages_audio import AudioPage
from .pages_home import HomePage
from .pages_scenes import ScenesPage
from .pages_settings import SettingsPage
from .widgets import NavButton


class VoiceLoader(QThread):
    ready = Signal(list)

    def run(self) -> None:
        try:
            voices = TTSEngine().list_voices()
        except Exception:
            voices = list(RU_VOICES)
        self.ready.emit(list(voices or RU_VOICES))


class SceneBuilder(QThread):
    built = Signal(list, str)
    failed = Signal(str)

    def __init__(self, spec: VideoSpec, parent=None) -> None:
        super().__init__(parent)
        self.spec = spec

    def run(self) -> None:
        spec = self.spec
        try:
            client = Pollinations(spec.pollinations_key) if spec.use_ai_scenario else None
            scenes, source = build_scenes(
                spec.prompt, spec.style, spec.duration, spec.per_scene, spec.seed,
                spec.use_ai_scenario, client,
            )
            self.built.emit(scenes, source)
        except Exception as error:
            self.failed.emit(str(error))


class MainWindow(QMainWindow):
    def __init__(self, load_voices: bool = True) -> None:
        super().__init__()
        self.settings = Settings.load()
        sound = SoundManager.instance()
        sound.enabled = self.settings.sound_enabled
        sound.hover_enabled = self.settings.hover_sound
        W.HOVER_SCALE_ENABLED = self.settings.hover_scale

        self.scenes: list[Scene] = []
        self.scenes_locked = False
        self.scenes_manual = False
        self.worker: Optional[PipelineWorker] = None
        self.builder: Optional[SceneBuilder] = None
        self._voice_loader: Optional[VoiceLoader] = None
        self._voice_waiters: list[Callable[[list], None]] = []
        self._voices: Optional[list] = None if load_voices else list(RU_VOICES)
        self._regen_queued = False
        self._closing = False
        self._debounce = QTimer(self)
        self._debounce.setInterval(900)
        self._debounce.setSingleShot(True)
        self._debounce.timeout.connect(self._auto_regen_scenes)

        self.setWindowTitle("DozaAi — бесплатная ИИ-видеомастерская")
        self.setMinimumSize(1120, 720)
        self.resize(1220, 800)
        icon = resource_path("assets/icon.ico")
        if icon.exists():
            self.setWindowIcon(QIcon(str(icon)))

        central = QWidget()
        self.setCentralWidget(central)
        root = QHBoxLayout(central)
        root.setContentsMargins(0, 0, 0, 0)
        root.setSpacing(0)
        self.stack = QStackedWidget()
        root.addWidget(self._build_sidebar())
        root.addWidget(self.stack, 1)

        self.home = HomePage(self.settings, self.provide_voices, self.start_generation)
        self.home.prompt_edit.textChanged.connect(self._schedule_scene_regen)
        for chip in self.home.chips:
            chip.clicked.connect(self._schedule_scene_regen)
        self.home.dur_row.slider.valueChanged.connect(self._schedule_scene_regen)
        self.home.scene_row.slider.valueChanged.connect(self._schedule_scene_regen)
        self.home.on_cancel = self.cancel_generation
        self.scenes_page = ScenesPage(self.get_scenes, self.apply_scenes, self.regenerate_scenes)
        self.audio_page = AudioPage(self.settings, self.provide_voices, self._on_settings_changed)
        self.settings_page = SettingsPage(self.settings, self._on_settings_changed)
        for page in (self.home, self.scenes_page, self.audio_page, self.settings_page):
            self.stack.addWidget(page)

    def _build_sidebar(self) -> QWidget:
        bar = QFrame()
        bar.setFixedWidth(238)
        bar.setStyleSheet("QFrame { background-color: #131311; border-right: 1px solid #2C2C26; }")
        layout = QVBoxLayout(bar)
        layout.setContentsMargins(14, 16, 14, 14)
        layout.setSpacing(6)
        logo = QLabel()
        pixmap = QPixmap(str(resource_path("assets/logo.png")))
        if not pixmap.isNull():
            logo.setPixmap(pixmap.scaledToHeight(54))
        layout.addWidget(logo)
        name = QLabel("DozaAi")
        name.setStyleSheet("font-size:24px; font-weight:800; color:#FFD60A;")
        layout.addWidget(name)
        tagline = QLabel("ИИ-видеомастерская")
        tagline.setObjectName("muted")
        layout.addWidget(tagline)
        layout.addSpacing(14)

        self.nav_group = QButtonGroup(self)
        self.nav_group.setExclusive(True)
        self.nav_buttons = []
        for text, index in [("Главная", 0), ("Сцены", 1), ("Голос и музыка", 2), ("Настройки", 3)]:
            button = NavButton(text)
            button.clicked.connect(lambda _=False, i=index: self._navigate(i))
            self.nav_group.addButton(button)
            layout.addWidget(button)
            self.nav_buttons.append((button, index))
        self.nav_buttons[0][0].setChecked(True)
        layout.addStretch(1)
        footer = QLabel(f"автор: {__author__}\nTelegram: {__telegram__}\nv{__version__}")
        footer.setStyleSheet("color:#9C967F; font-size:12px;")
        layout.addWidget(footer)
        return bar

    def _navigate(self, index: int) -> None:
        self.stack.setCurrentIndex(index)
        if index == 2 and hasattr(self, "audio_page"):
            self.audio_page.apply_settings()

    # ------------------------------------------------------------------
    def provide_voices(self, callback: Callable[[list], None], force: bool = False) -> None:
        if force:
            self._voices = None
            _voice_cache["ts"] = 0.0
        if self._voices is not None:
            callback(self._voices)
            return
        self._voice_waiters.append(callback)
        if self._voice_loader is None or not self._voice_loader.isRunning():
            self._voice_loader = VoiceLoader(self)
            self._voice_loader.ready.connect(self._voices_ready)
            self._voice_loader.start()

    def _voices_ready(self, voices: list) -> None:
        self._voices = voices
        waiters, self._voice_waiters = self._voice_waiters, []
        for callback in waiters:
            try:
                callback(voices)
            except Exception as error:
                self.home.on_log(f"⚠ Не удалось применить список голосов: {error}")

    # ------------------------------------------------------------------
    def _schedule_scene_regen(self, *args) -> None:
        if not self.scenes_manual:
            # Старая раскадровка больше не считается актуальной для нового промпта.
            self.scenes_locked = False
            self.home.scenes_locked = False
        self._debounce.start()

    def get_scenes(self) -> list[Scene]:
        return self.scenes

    def apply_scenes(self, scenes: list[Scene], locked: bool, manual: Optional[bool] = None) -> None:
        if manual is None:
            manual = bool(locked)  # вызов из редактора — ручное применение
        self.scenes = scenes
        self.scenes_locked = locked
        self.scenes_manual = bool(manual)
        self.home.apply_scenes(scenes, locked)
        if manual:
            self._regen_queued = False
            self._debounce.stop()

    def regenerate_scenes(self) -> None:
        if self._closing or (self.worker is not None and self.worker.isRunning()):
            return
        if self.builder is not None and self.builder.isRunning():
            self._regen_queued = True
            return
        if not self.scenes_manual:
            self.scenes_locked = False
            self.home.scenes_locked = False
        spec = copy.deepcopy(self.home.build_spec())
        spec.lock_scenes = False
        spec.scenes = []
        self._regen_queued = False
        self.audio_page.apply_settings()
        self.builder = SceneBuilder(spec, self)
        self.builder.built.connect(self._on_scenes_built)
        self.builder.failed.connect(lambda message: self.home.on_log(f"⚠ Пересборка сцен: {message}"))
        self.builder.finished.connect(self._on_builder_finished)
        self.builder.start()

    def _auto_regen_scenes(self) -> None:
        if self.scenes_manual or self._closing:
            return
        if self.worker is not None and self.worker.isRunning():
            return
        if len(self.home.prompt_edit.toPlainText().strip()) >= 3:
            self.regenerate_scenes()

    def _on_scenes_built(self, scenes: list[Scene], source: str) -> None:
        if self._closing or (self.worker is not None and self.worker.isRunning()):
            return
        # Автоматическая раскадровка фиксируется для следующего запуска,
        # но остаётся обновляемой при изменении промпта/стиля/длительности.
        self.apply_scenes(scenes, True, manual=False)
        self.scenes_page.rebuild()
        source_name = {"ai": "ИИ", "local": "локальные шаблоны", "ручной": "вручную"}.get(source, source)
        self.home.on_log(f"Раскадровка готова: {len(scenes)} сцен · источник: {source_name}")

    def _on_builder_finished(self) -> None:
        if self._regen_queued and not self._closing:
            self._regen_queued = False
            QTimer.singleShot(0, self.regenerate_scenes)

    # ------------------------------------------------------------------
    def start_generation(self, spec: VideoSpec) -> None:
        if self.worker is not None and self.worker.isRunning():
            self.home.set_running(True)
            return
        self._regen_queued = False
        self.audio_page.apply_settings()
        self.worker = PipelineWorker(copy.deepcopy(spec), self.settings, self)
        self.worker.progress.connect(self.home.on_progress)
        self.worker.log.connect(self.home.on_log)
        self.worker.done.connect(self.home.on_done)
        self.worker.failed.connect(self.home.on_failed)
        self.worker.finished.connect(self._worker_finished)
        self.home.set_running(True)
        self.worker.start()

    def _worker_finished(self) -> None:
        self.home.set_running(False)

    def cancel_generation(self) -> None:
        if self.worker is not None and self.worker.isRunning():
            self.worker.cancel()
            self.home.cancel_btn.setEnabled(False)
            self.home.on_log("Отправлен запрос на отмену…")

    # ------------------------------------------------------------------
    def _on_settings_changed(self) -> None:
        sound = SoundManager.instance()
        sound.enabled = self.settings.sound_enabled
        sound.hover_enabled = self.settings.hover_sound
        W.HOVER_SCALE_ENABLED = self.settings.hover_scale
        if hasattr(self, "home"):
            self.home.apply_settings()

    def closeEvent(self, event) -> None:  # noqa: N802
        self._closing = True
        self._debounce.stop()
        if self.worker is not None and self.worker.isRunning():
            self.worker.cancel()
        self.audio_page.shutdown()
        threads = [self.worker, self.builder, self._voice_loader, self.audio_page._prev_thread]
        for thread in threads:
            if thread is not None and thread.isRunning():
                thread.wait(5000)
        if any(thread is not None and thread.isRunning() for thread in threads):
            self._closing = False
            QMessageBox.information(
                self, "DozaAi",
                "Сетевой запрос ещё завершается. Подождите несколько секунд и закройте программу снова.",
            )
            event.ignore()
            return
        event.accept()
