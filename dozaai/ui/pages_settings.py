"""Страница «Настройки»: параметры генерации, звук, ключи и блок об авторе."""
from __future__ import annotations

from typing import Callable, Optional

from PySide6.QtGui import QPixmap
from PySide6.QtWidgets import (
    QFileDialog,
    QFrame,
    QHBoxLayout,
    QLabel,
    QLineEdit,
    QMessageBox,
    QScrollArea,
    QVBoxLayout,
    QWidget,
)

from .. import __version__, __author__, __telegram__
from ..config import Settings
from ..sounds import SoundManager
from .widgets import Card, HoverButton, SectionTitle, SelectRow, ToggleRow

RESOLUTIONS = [("1280x720", "1280 × 720 (HD)"), ("1920x1080", "1920 × 1080 (Full HD)")]
FPSS = [("24", "24 кадр/с"), ("30", "30 кадр/с")]
ENGINES = [
    ("local", "Doza Core — локальный генератор (оффлайн)"),
    ("pollinations", "Pollinations — онлайн, бесплатно"),
    ("horde", "AI-Horde — онлайн, бесплатно"),
]


class SettingsPage(QWidget):
    def __init__(self, settings: Settings, onChanged: Callable[[], None],
                 parent: Optional[QWidget] = None) -> None:
        super().__init__(parent)
        self.settings = settings
        self.onChanged = onChanged
        self._build_ui()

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

        # --- генерация
        card = Card()
        v = QVBoxLayout(card)
        v.addWidget(SectionTitle("Генерация"))
        dir_row = QHBoxLayout()
        self.dir_edit = QLineEdit(self.settings.output_dir)
        self.dir_edit.setPlaceholderText("Папка для готовых видео")
        self.dir_edit.editingFinished.connect(self._save)
        browse = HoverButton("Обзор…", scale=1.03)
        browse.clicked.connect(self._browse)
        dir_row.addWidget(self.dir_edit, 1)
        dir_row.addWidget(browse)
        v.addWidget(QLabel("Папка сохранения:"))
        v.addLayout(dir_row)
        self.res_row = SelectRow("Разрешение по умолчанию:", RESOLUTIONS)
        self.res_row.set_current(self.settings.resolution)
        self.res_row.combo.currentIndexChanged.connect(lambda _: self._save())
        v.addWidget(self.res_row)
        self.fps_row = SelectRow("Кадр/с по умолчанию:", FPSS)
        self.fps_row.set_current(str(self.settings.fps))
        self.fps_row.combo.currentIndexChanged.connect(lambda _: self._save())
        v.addWidget(self.fps_row)
        self.engine_row = SelectRow("Движок картинок:", ENGINES)
        self.engine_row.set_current(self.settings.image_engine)
        self.engine_row.combo.currentIndexChanged.connect(lambda _: self._save())
        v.addWidget(self.engine_row)
        self.ai_scenario = ToggleRow(
            "ИИ-сценарист (Pollinations): раскладывать промпт в сцены",
            checked=self.settings.use_ai_scenario,
            tooltip="Бесплатный лимит: 1 запрос / 30 сек. При недоступности — локальные шаблоны.",
        )
        self.ai_scenario.check.stateChanged.connect(lambda _: self._save())
        v.addWidget(self.ai_scenario)
        warn = QLabel("Без ключа Pollinations работает с лимитами (1 кадр / 45 сек). "
                      "Свой бесплатный ключ можно вставить ниже — лимиты вырастут.")
        warn.setObjectName("muted")
        warn.setWordWrap(True)
        v.addWidget(warn)
        self.key_edit = QLineEdit(self.settings.pollinations_key)
        self.key_edit.setPlaceholderText("Ключ Pollinations (необязательно, sk_…)"
        )
        self.key_edit.setEchoMode(QLineEdit.EchoMode.Password)
        self.key_edit.editingFinished.connect(self._save)
        v.addWidget(self.key_edit)
        lay.addWidget(card)

        # --- интерфейс и звук
        card = Card()
        v = QVBoxLayout(card)
        v.addWidget(SectionTitle("Интерфейс и звук"))
        self.snd = ToggleRow("Звуки интерфейса", checked=self.settings.sound_enabled)
        self.snd.check.stateChanged.connect(lambda _: self._save())
        v.addWidget(self.snd)
        self.hov_snd = ToggleRow("Звук при наведении курсора", checked=self.settings.hover_sound)
        self.hov_snd.check.stateChanged.connect(lambda _: self._save())
        v.addWidget(self.hov_snd)
        self.hov_scale = ToggleRow("Увеличение кнопок при наведении", checked=self.settings.hover_scale)
        self.hov_scale.check.stateChanged.connect(lambda _: self._save())
        v.addWidget(self.hov_scale)
        lay.addWidget(card)

        # --- о программе
        card = Card()
        v = QVBoxLayout(card)
        v.addWidget(SectionTitle("О программе"))
        logo = QLabel()
        from ..util import resource_path

        pix = QPixmap(str(resource_path("assets/logo.png")))
        if not pix.isNull():
            logo.setPixmap(pix.scaledToHeight(84))
        v.addWidget(logo)
        name = QLabel("DozaAi — бесплатная ИИ-видеомастерская")
        name.setStyleSheet("font-size:20px; font-weight:800; color:#FFD60A;")
        v.addWidget(name)
        author = QLabel(f"Автор: {__author__}   ·   Telegram: {__telegram__}   ·   версия {__version__}")
        author.setStyleSheet("font-weight:700;")
        v.addWidget(author)
        about = QLabel(
            "Многоминутные видео из текста: сценарий, озвучка, музыка, субтитры и финальная заставка — "
            "полностью на русском и бесплатно."
        )
        about.setWordWrap(True)
        about.setObjectName("muted")
        v.addWidget(about)
        v.addWidget(QLabel("<b>Встроенные движки генерации:</b>"))
        engines = QLabel(
            "● Doza Core — локальный процедурный генератор (оффлайн, без лимитов)<br>"
            "● Pollinations.AI — ИИ-кадры и ИИ-сценарист (без ключа, бесплатно)<br>"
            "● AI-Horde (Stable Horde) — комьюнити-генерация кадров (без ключа)<br>"
            "● Edge-TTS — русские голоса диктора (бесплатно) + офлайн-фолбэк<br>"
            "● Процедурная музыка — синтез без лицензий"
        )
        engines.setWordWrap(True)
        v.addWidget(engines)
        disc = QLabel(
            "Честно: полностью бесплатных «больших» видео-нейросетей (Veo, Kling, Runway) с открытым API не "
            "существует — они дают платные ключи. Поэтому DozaAi гарантированно работает на локальном генераторе "
            "и бесплатных сервисах; собственный ключ Pollinations можно указать выше."
        )
        disc.setWordWrap(True)
        disc.setObjectName("muted")
        v.addWidget(disc)
        lay.addWidget(card)

        # --- кнопки
        btns = QHBoxLayout()
        reset = HoverButton("Сбросить настройки", scale=1.03)
        reset.setObjectName("dangerButton")
        reset.clicked.connect(self._reset)
        open_dir = HoverButton("Папка программы", scale=1.03)
        open_dir.clicked.connect(self._open_appdir)
        btns.addWidget(reset)
        btns.addWidget(open_dir)
        btns.addStretch(1)
        lay.addLayout(btns)
        lay.addStretch(1)

    # ------------------------------------------------------------------
    def _save(self) -> None:
        s = self.settings
        s.output_dir = self.dir_edit.text().strip() or s.output_dir
        s.resolution = self.res_row.current()
        s.fps = int(self.fps_row.current())
        s.image_engine = self.engine_row.current()
        s.last_engine = s.image_engine
        s.use_ai_scenario = self.ai_scenario.is_checked()
        s.pollinations_key = self.key_edit.text().strip()
        s.sound_enabled = self.snd.is_checked()
        s.hover_sound = self.hov_snd.is_checked()
        s.hover_scale = self.hov_scale.is_checked()
        s.save()
        SoundManager.instance().enabled = s.sound_enabled
        SoundManager.instance().hover_enabled = s.hover_sound
        self.onChanged()

    def _browse(self) -> None:
        d = QFileDialog.getExistingDirectory(self, "Папка для видео", self.dir_edit.text())
        if d:
            self.dir_edit.setText(d)
            self._save()

    def _reset(self) -> None:
        answer = QMessageBox.question(self, "DozaAi", "Сбросить все настройки к заводским?")
        if answer != QMessageBox.StandardButton.Yes:
            return
        from ..util import app_data_dir, ensure_dir

        defaults = Settings()
        defaults.output_dir = str(ensure_dir(app_data_dir() / "videos"))
        for key, value in defaults.to_dict().items():
            setattr(self.settings, key, value)
        self.settings.save()
        self.apply_settings()
        self.onChanged()
        QMessageBox.information(self, "DozaAi", "Настройки восстановлены.")

    def apply_settings(self) -> None:
        """Обновить виджеты после сброса или внешнего изменения настроек."""
        s = self.settings
        combos = [self.res_row.combo, self.fps_row.combo, self.engine_row.combo]
        checks = [self.ai_scenario.check, self.snd.check, self.hov_snd.check, self.hov_scale.check]
        for widget in combos + checks:
            widget.blockSignals(True)
        try:
            self.dir_edit.setText(s.output_dir)
            self.key_edit.setText(s.pollinations_key)
            self.res_row.set_current(s.resolution)
            self.fps_row.set_current(str(s.fps))
            self.engine_row.set_current(s.image_engine)
            self.ai_scenario.set_checked(s.use_ai_scenario)
            self.snd.set_checked(s.sound_enabled)
            self.hov_snd.set_checked(s.hover_sound)
            self.hov_scale.set_checked(s.hover_scale)
        finally:
            for widget in combos + checks:
                widget.blockSignals(False)

    def _open_appdir(self) -> None:
        from ..util import app_data_dir
        from .pages_home import open_folder

        open_folder(str(app_data_dir()))
