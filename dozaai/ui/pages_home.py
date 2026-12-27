"""Главная страница DozaAi: промпт, стили, движки, запуск генерации, прогресс, история."""
from __future__ import annotations

import os
import subprocess
import sys
import time
from pathlib import Path
from typing import Callable, List, Optional

from PySide6.QtCore import Qt
from PySide6.QtGui import QPixmap
from PySide6.QtWidgets import (
    QFrame,
    QGridLayout,
    QHBoxLayout,
    QLabel,
    QListWidget,
    QMessageBox,
    QScrollArea,
    QTextEdit,
    QVBoxLayout,
    QWidget,
)

from .. import __version__
from ..config import Settings, load_history
from ..engines.palettes import STYLES, STYLE_ORDER
from ..model import VideoSpec
from ..sounds import SoundManager
from ..util import hash_seed, human_duration, safe_filename
from .widgets import (
    Card,
    Chip,
    HoverButton,
    LogView,
    SectionTitle,
    SelectRow,
    SliderRow,
    StageProgress,
)

RESOLUTIONS = [("1280x720", "1280 × 720 (HD)"), ("1920x1080", "1920 × 1080 (Full HD)")]
FPSS = [("24", "24 кадр/с (кино)"), ("30", "30 кадр/с")]
ENGINES = [
    ("local", "Doza Core — локальный генератор (оффлайн, без лимитов)"),
    ("pollinations", "Pollinations — ИИ-кадры онлайн (бесплатно, лимит ~45 с/кадр)"),
    ("horde", "AI-Horde — комьюнити-ИИ онлайн (бесплатно, очередь)"),
]
MUSIC_STYLES = [
    ("chill", "Чилл"), ("epic", "Эпик"), ("cyber", "Киберпанк"),
    ("lofi", "Лоуфай"), ("dance", "Танцпол"), ("none", "Без музыки"),
]


class HomePage(QWidget):
    def __init__(self, settings: Settings, voices_provider: Callable[[Callable[[list]], None], None],
                 on_start: Callable[[VideoSpec], None], parent: Optional[QWidget] = None) -> None:
        super().__init__(parent)
        self.settings = settings
        self.voices_provider = voices_provider
        self.on_start = on_start
        self.worker_running = False
        self._build_ui()
        self._load_history()

    # ------------------------------------------------------------------
    def _build_ui(self) -> None:
        root = QVBoxLayout(self)
        root.setContentsMargins(22, 18, 22, 18)
        root.setSpacing(14)

        scroll = QScrollArea()
        scroll.setWidgetResizable(True)
        scroll.setFrameShape(QFrame.Shape.NoFrame)
        inner = QWidget()
        lay = QVBoxLayout(inner)
        lay.setContentsMargins(0, 0, 0, 0)
        lay.setSpacing(14)
        scroll.setWidget(inner)
        root.addWidget(scroll, 1)

        # --- шапка
        header = QHBoxLayout()
        logo = QLabel()
        pix = QPixmap(str(self._asset("assets/logo.png")))
        if not pix.isNull():
            logo.setPixmap(pix.scaledToHeight(64, Qt.TransformationMode.SmoothTransformation))
        title_box = QVBoxLayout()
        t = QLabel("DozaAi")
        t.setObjectName("bigTitle")
        st = QLabel("Бесплатная ИИ-видеомастерская · многоминутные видео без подписки")
        st.setObjectName("muted")
        title_box.addWidget(t)
        title_box.addWidget(st)
        header.addWidget(logo)
        header.addLayout(title_box, 1)
        ver = QLabel(f"v{__version__}")
        ver.setObjectName("muted")
        header.addWidget(ver)
        lay.addLayout(header)

        # --- замысел
        card = Card()
        v = QVBoxLayout(card)
        v.addWidget(SectionTitle("Замысел видео"))
        self.prompt_edit = QTextEdit()
        self.prompt_edit.setPlaceholderText(
            "Опишите видео: например, «Ночное путешествие по неоновому мегаполису под дождём» "
            "или «Спокойный рассвет над горным лесом»"
        )
        self.prompt_edit.setFixedHeight(92)
        self.prompt_edit.setText(self.settings.last_prompt)
        self.prompt_edit.textChanged.connect(self._on_prompt_changed)
        v.addWidget(self.prompt_edit)
        self.counter = QLabel("0 символов")
        self.counter.setObjectName("muted")
        v.addWidget(self.counter)

        v.addWidget(SectionTitle("Стиль картинки"))
        chips_grid = QGridLayout()
        chips_grid.setSpacing(8)
        self.chips: List[Chip] = []
        for i, key in enumerate(STYLE_ORDER):
            c = Chip(STYLES[key]["name"])
            c.setProperty("styleKey", key)
            c.clicked.connect(lambda checked=False, k=key: self._select_style(k))
            self.chips.append(c)
            chips_grid.addWidget(c, i // 5, i % 5)
        v.addLayout(chips_grid)
        self._select_style(self.settings.last_style or "cinema")
        lay.addWidget(card)

        # --- движок и параметры
        card = Card()
        v = QVBoxLayout(card)
        v.addWidget(SectionTitle("Движок и параметры"))
        self.engine_row = SelectRow("Картинки сцен:", ENGINES)
        self.engine_row.set_current(self.settings.last_engine or self.settings.image_engine)
        v.addWidget(self.engine_row)
        self.res_row = SelectRow("Разрешение:", RESOLUTIONS)
        self.res_row.set_current(self.settings.resolution)
        v.addWidget(self.res_row)
        self.fps_row = SelectRow("Частота кадров:", FPSS)
        self.fps_row.set_current(str(self.settings.fps))
        v.addWidget(self.fps_row)
        self.dur_row = SliderRow("Длительность:", 30, 600, self.settings.duration, step=10,
                                 fmt=lambda v: f"{int(v)} с ({human_duration(v)})")
        v.addWidget(self.dur_row)
        self.scene_row = SliderRow("Длина сцены:", 4, 12, self.settings.per_scene, step=1,
                                   fmt=lambda v: f"{int(v)} с · сцен ≈ {int(self.dur_row.value() / max(1, v))}")
        self.dur_row.slider.valueChanged.connect(lambda _: self._update_scene_label())
        self.scene_row.slider.valueChanged.connect(lambda _: self._update_scene_label())
        v.addWidget(self.scene_row)
        lay.addWidget(card)

        # --- голос и музыка
        card = Card()
        v = QVBoxLayout(card)
        v.addWidget(SectionTitle("Голос и музыка"))
        self.voice_row = SelectRow("Голос диктора:", [("…", "Загружаю голоса…")])
        v.addWidget(self.voice_row)
        self.voices_provider(self._on_voices)
        self.music_row = SelectRow("Музыка:", MUSIC_STYLES)
        self.music_row.set_current(self.settings.music_style)
        v.addWidget(self.music_row)
        self.music_vol = SliderRow("Громкость музыки:", 0, 100, int(self.settings.music_volume * 100),
                                   step=5, fmt=lambda v: f"{int(v)}%")
        v.addWidget(self.music_vol)
        self.narr_vol = SliderRow("Громкость голоса:", 0, 150, int(self.settings.narration_volume * 100),
                                  step=5, fmt=lambda v: f"{int(v)}%")
        v.addWidget(self.narr_vol)
        lay.addWidget(card)

        # --- запуск
        btns = QHBoxLayout()
        self.start_btn = HoverButton("Сгенерировать видео", scale=1.045)
        self.start_btn.setObjectName("primaryButton")
        self.start_btn.setMinimumHeight(52)
        self.start_btn.clicked.connect(self._on_start)
        self.cancel_btn = HoverButton("Отмена", scale=1.03)
        self.cancel_btn.setObjectName("dangerButton")
        self.cancel_btn.setVisible(False)
        self.cancel_btn.clicked.connect(self._on_cancel)
        btns.addWidget(self.start_btn, 1)
        btns.addWidget(self.cancel_btn)
        lay.addLayout(btns)

        # --- прогресс
        self.progress = StageProgress()
        lay.addWidget(self.progress)
        self.log = LogView()
        self.log.setFixedHeight(130)
        lay.addWidget(self.log)

        # --- результат
        self.result = Card()
        rv = QVBoxLayout(self.result)
        rv.addWidget(SectionTitle("Готовое видео"))
        self.result_body = QHBoxLayout()
        self.thumb = QLabel()
        self.thumb.setFixedSize(256, 144)
        self.thumb.setStyleSheet("background:#111; border-radius:10px;")
        self.thumb.setAlignment(Qt.AlignmentFlag.AlignCenter)
        self.result_info = QVBoxLayout()
        self.result_name = QLabel("")
        self.result_name.setStyleSheet("font-weight:800; font-size:15px; color:#FFD60A;")
        self.result_path = QLabel("")
        self.result_path.setObjectName("muted")
        self.result_path.setWordWrap(True)
        self.result_info.addWidget(self.result_name)
        self.result_info.addWidget(self.result_path)
        self.result_info.addStretch(1)
        open_file = HoverButton("Открыть видео", scale=1.04)
        open_file.clicked.connect(self._open_result_file)
        open_dir = HoverButton("Открыть папку", scale=1.04)
        open_dir.clicked.connect(self._open_result_dir)
        self.result_info.addWidget(open_file)
        self.result_info.addWidget(open_dir)
        self.result_body.addWidget(self.thumb)
        self.result_body.addLayout(self.result_info, 1)
        rv.addLayout(self.result_body)
        self.result.setVisible(False)
        lay.addWidget(self.result)

        # --- история
        card = Card()
        v = QVBoxLayout(card)
        v.addWidget(SectionTitle("История генераций"))
        self.history = QListWidget()
        self.history.setFixedHeight(150)
        self.history.setToolTip("Двойной клик — открыть готовое видео")
        self.history.itemDoubleClicked.connect(self._history_open)
        v.addWidget(self.history)
        lay.addWidget(card)

        lay.addStretch(1)
        self._on_prompt_changed()
        self._update_scene_label()

    # ------------------------------------------------------------------
    @staticmethod
    def _asset(rel: str) -> Path:
        from ..util import resource_path

        return resource_path(rel)

    def _on_prompt_changed(self) -> None:
        n = len(self.prompt_edit.toPlainText())
        self.counter.setText(f"{n} символов")

    def _select_style(self, key: str) -> None:
        for c in self.chips:
            c.setChecked(c.property("styleKey") == key)
        self.settings.last_style = key

    def selected_style(self) -> str:
        for c in self.chips:
            if c.isChecked():
                return c.property("styleKey") or "cinema"
        return "cinema"

    def _update_scene_label(self) -> None:
        scenes = int(self.dur_row.value() / max(1, self.scene_row.value()))
        self.scene_row.val_label.setText(f"{int(self.scene_row.value())} с · сцен ≈ {scenes}")

    # ------------------------------------------------------------------
    def _on_voices(self, voices: list) -> None:
        self.voice_row.combo.clear()
        for vid, label in voices:
            self.voice_row.combo.addItem(label, vid)
        if not self.voice_row.set_current(self.settings.voice_id):
            if self.voice_row.combo.count() > 0:
                self.voice_row.combo.setCurrentIndex(0)
                self.settings.voice_id = self.voice_row.current()

    # ------------------------------------------------------------------
    def build_spec(self) -> VideoSpec:
        s = self.settings
        spec = VideoSpec()
        spec.prompt = self.prompt_edit.toPlainText().strip()
        spec.style = self.selected_style()
        try:
            rw, rh = self.res_row.current().split("x")
            spec.width, spec.height = int(rw), int(rh)
        except (ValueError, AttributeError):
            spec.width, spec.height = 1280, 720
        spec.fps = int(self.fps_row.current())
        spec.duration = self.dur_row.value()
        spec.per_scene = self.scene_row.value()
        spec.seed = (hash_seed(spec.prompt) + int(time.time())) & 0x7FFFFFFF
        selected_voice = self.voice_row.current()
        spec.voice_id = selected_voice if selected_voice not in (None, "", "…") else s.voice_id
        spec.voice_rate = s.voice_rate
        spec.voice_label = self.voice_row.combo.currentText() if self.voice_row.combo.count() else s.voice_label
        spec.music_style = self.music_row.current()
        spec.music_volume = self.music_vol.value() / 100.0
        spec.narration_volume = self.narr_vol.value() / 100.0
        spec.image_engine = self.engine_row.current()
        spec.pollinations_key = s.pollinations_key
        spec.use_ai_scenario = s.use_ai_scenario
        spec.project_name = safe_filename(spec.prompt or "video", 40)
        spec.output_dir = s.output_dir
        spec.lock_scenes = bool(getattr(self, "scenes_locked", False)) and bool(self.scenes)
        spec.scenes = list(getattr(self, "scenes", []))
        s.last_engine = spec.image_engine
        s.image_engine = spec.image_engine
        s.last_prompt = spec.prompt
        s.last_style = spec.style
        s.duration = spec.duration
        s.per_scene = spec.per_scene
        s.resolution = self.res_row.current()
        s.fps = spec.fps
        s.voice_id = spec.voice_id
        s.voice_label = spec.voice_label
        s.music_style = spec.music_style
        s.music_volume = spec.music_volume
        s.narration_volume = spec.narration_volume
        s.save()
        return spec

    # ------------------------------------------------------------------
    def _on_start(self) -> None:
        prompt = self.prompt_edit.toPlainText().strip()
        if len(prompt) < 3:
            QMessageBox.warning(self, "DozaAi", "Опишите видео в поле «Замысел» (минимум 3 символа).")
            SoundManager.instance().error()
            return
        SoundManager.instance().start()
        spec = self.build_spec()
        self.result.setVisible(False)
        self.start_btn.setEnabled(False)
        self.cancel_btn.setVisible(True)
        self.progress.set_stage("Подготовка", 1, "Запускаю конвейер генерации…")
        self.on_start(spec)

    def _on_cancel(self) -> None:
        if self.on_cancel:
            self.on_cancel()

    on_cancel: Optional[Callable[[], None]] = None

    # ------------------------------------------------------------------
    def on_progress(self, stage: str, pct: int, msg: str) -> None:
        self.progress.set_stage(stage, pct, msg)

    def on_log(self, msg: str) -> None:
        self.log.add(msg)

    def on_done(self, path: str) -> None:
        self.worker_running = False
        self.start_btn.setEnabled(True)
        self.cancel_btn.setVisible(False)
        SoundManager.instance().success()
        self.progress.set_stage("Готово", 100, f"Видео сохранено: {path}")
        self.result_name.setText(Path(path).name)
        self.result_path.setText(path)
        self._last_result = path
        output = Path(path)
        candidates = [output.with_suffix(".png")]
        candidates += sorted(output.parent.glob("*/thumb.png"), key=lambda p: p.stat().st_mtime, reverse=True)
        for candidate in candidates:
            if not candidate.exists():
                continue
            pixmap = QPixmap(str(candidate))
            if not pixmap.isNull():
                self.thumb.setPixmap(pixmap.scaled(256, 144, Qt.AspectRatioMode.KeepAspectRatio,
                                                   Qt.TransformationMode.SmoothTransformation))
                break
        else:
            self.thumb.setText("▶")
            self.thumb.setStyleSheet("background:#111; border-radius:10px; color:#FFD60A; font-size:40px;")
        self.result.setVisible(True)
        self._load_history()

    def on_failed(self, msg: str) -> None:
        self.worker_running = False
        self.start_btn.setEnabled(True)
        self.cancel_btn.setVisible(False)
        if msg == "Отменено пользователем":
            self.progress.set_stage("Отменено", 0, "Генерация остановлена; частичные файлы удалены")
            return
        SoundManager.instance().error()
        self.progress.set_stage("Ошибка", 0, msg)
        QMessageBox.critical(self, "DozaAi — ошибка генерации", msg)

    def set_running(self, running: bool) -> None:
        self.worker_running = running
        self.start_btn.setEnabled(not running)
        self.cancel_btn.setEnabled(True)
        self.cancel_btn.setVisible(running)

    # ------------------------------------------------------------------
    _last_result: str = ""

    def _open_result_file(self) -> None:
        if self._last_result:
            open_external(self._last_result)

    def _open_result_dir(self) -> None:
        if self._last_result:
            open_folder(self._last_result)

    # ------------------------------------------------------------------
    def _load_history(self) -> None:
        self.history.clear()
        for item in reversed(load_history()):
            name = item.get("name", "")
            ts = float(item.get("ts", 0))
            dur = float(item.get("duration", 0))
            when = time.strftime("%d.%m.%Y %H:%M", time.localtime(ts)) if ts else "—"
            self.history.addItem(f"▶ {name}   ·   {when}   ·   {human_duration(dur)}")

    def _history_open(self) -> None:
        row = self.history.currentRow()
        items = list(reversed(load_history()))
        if 0 <= row < len(items):
            path = items[row].get("path", "")
            if path and Path(path).exists():
                open_external(path)
            else:
                open_folder(self.settings.output_dir)

    # ------------------------------------------------------------------
    def apply_scenes(self, scenes: list, locked: bool) -> None:
        self.scenes = scenes
        self.scenes_locked = locked

    def apply_settings(self) -> None:
        """Синхронизировать контролы с настройками без рекурсивного сохранения."""
        s = self.settings
        combos = [self.engine_row.combo, self.res_row.combo, self.fps_row.combo,
                  self.voice_row.combo, self.music_row.combo]
        sliders = [self.dur_row.slider, self.scene_row.slider,
                   self.music_vol.slider, self.narr_vol.slider]
        for widget in combos + sliders:
            widget.blockSignals(True)
        try:
            self.engine_row.set_current(s.last_engine or s.image_engine)
            self.res_row.set_current(s.resolution)
            self.fps_row.set_current(str(s.fps))
            self.voice_row.set_current(s.voice_id)
            self.music_row.set_current(s.music_style)
            self.dur_row.set_value(s.duration)
            self.scene_row.set_value(s.per_scene)
            self.music_vol.set_value(s.music_volume * 100)
            self.narr_vol.set_value(s.narration_volume * 100)
            self._select_style(s.last_style or "cinema")
        finally:
            for widget in combos + sliders:
                widget.blockSignals(False)
        self._update_scene_label()


def open_external(path: str) -> None:
    """Открыть файл системной программой, не блокируя интерфейс."""
    try:
        if sys.platform == "win32":
            os.startfile(path)  # noqa: S606
        elif sys.platform == "darwin":
            subprocess.Popen(["open", path], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        else:
            subprocess.Popen(["xdg-open", path], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except OSError:
        pass


def open_folder(path: str) -> None:
    p = Path(path)
    folder = str(p if p.is_dir() else p.parent)
    try:
        if sys.platform == "win32":
            os.startfile(folder)  # noqa: S606
        elif sys.platform == "darwin":
            subprocess.Popen(["open", folder], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        else:
            subprocess.Popen(["xdg-open", folder], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except OSError:
        pass
