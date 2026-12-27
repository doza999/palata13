"""Страница «Голос и музыка»: голоса, превью, музыка и громкости."""
from __future__ import annotations

import time
from typing import Callable, Optional

from PySide6.QtCore import QThread, QUrl, Signal
from PySide6.QtMultimedia import QAudioOutput, QMediaPlayer
from PySide6.QtWidgets import (
    QFrame,
    QHBoxLayout,
    QLabel,
    QMessageBox,
    QScrollArea,
    QVBoxLayout,
    QWidget,
)

from ..config import Settings
from ..engines.tts import TTSEngine
from ..sounds import SoundManager
from ..util import app_data_dir, ensure_dir
from .widgets import Card, HoverButton, SectionTitle, SelectRow, SliderRow

MUSIC_STYLES = [
    ("chill", "Чилл"), ("epic", "Эпик"), ("cyber", "Киберпанк"),
    ("lofi", "Лоуфай"), ("dance", "Танцпол"), ("none", "Без музыки"),
]


class PreviewVoiceWorker(QThread):
    done = Signal(str, str)

    def __init__(self, text: str, output, voice_id: str, rate: float, parent=None) -> None:
        super().__init__(parent)
        self.text = text
        self.output = output
        self.voice_id = voice_id
        self.rate = rate

    def run(self) -> None:
        try:
            path = TTSEngine().synth(self.text, self.output, self.voice_id, self.rate)
        except Exception as error:
            self.done.emit("", str(error))
        else:
            self.done.emit(str(path), "")


class AudioPage(QWidget):
    def __init__(self, settings: Settings,
                 voices_provider: Callable[..., None],
                 on_changed: Optional[Callable[[], None]] = None,
                 parent: Optional[QWidget] = None) -> None:
        super().__init__(parent)
        self.settings = settings
        self.voices_provider = voices_provider
        self.on_changed = on_changed
        self._prev_thread: Optional[PreviewVoiceWorker] = None
        self.player = QMediaPlayer(self)
        self.audio_out = QAudioOutput(self)
        self.player.setAudioOutput(self.audio_out)
        self.audio_out.setVolume(0.9)
        self.player.errorOccurred.connect(self._on_player_error)
        self._build_ui()
        self.voices_provider(self._on_voices)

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

        card = Card()
        v = QVBoxLayout(card)
        v.addWidget(SectionTitle("Голос диктора"))
        info = QLabel(
            "Голоса — Edge-TTS (бесплатно, нужен интернет) с автоматическим офлайн-фолбэком "
            "на системные голоса Windows. Озвучка синтезируется по сценам и синхронизируется с субтитрами."
        )
        info.setObjectName("muted")
        info.setWordWrap(True)
        v.addWidget(info)
        self.voice_row = SelectRow("Голос:", [("…", "Загружаю голоса…")], width=340)
        v.addWidget(self.voice_row)
        buttons = QHBoxLayout()
        self.preview_btn = HoverButton("Прослушать голос", scale=1.04)
        self.preview_btn.clicked.connect(self._preview_voice)
        self.refresh_btn = HoverButton("Обновить список", scale=1.04)
        self.refresh_btn.setObjectName("ghostButton")
        self.refresh_btn.clicked.connect(self._refresh_voices)
        buttons.addWidget(self.preview_btn)
        buttons.addWidget(self.refresh_btn)
        buttons.addStretch(1)
        v.addLayout(buttons)
        self.voice_rate = SliderRow("Темп речи:", 60, 160, int(self.settings.voice_rate * 100), step=5,
                                    fmt=lambda value: f"{int(value)}%")
        self.voice_rate.slider.valueChanged.connect(lambda _: self._save())
        v.addWidget(self.voice_rate)
        self.voice_status = QLabel("")
        self.voice_status.setObjectName("muted")
        self.voice_status.setWordWrap(True)
        v.addWidget(self.voice_status)
        lay.addWidget(card)

        card = Card()
        v = QVBoxLayout(card)
        v.addWidget(SectionTitle("Музыка"))
        music_info = QLabel(
            "Фоновая музыка синтезируется процедурно (numpy) — без лицензий и интернета. "
            "Она автоматически подгоняется под всю длительность видео."
        )
        music_info.setObjectName("muted")
        music_info.setWordWrap(True)
        v.addWidget(music_info)
        self.music_row = SelectRow("Стиль музыки:", MUSIC_STYLES, width=340)
        self.music_row.set_current(self.settings.music_style)
        self.music_row.combo.currentIndexChanged.connect(lambda _: self._save())
        v.addWidget(self.music_row)
        buttons = QHBoxLayout()
        self.music_preview = HoverButton("Прослушать фрагмент", scale=1.04)
        self.music_preview.clicked.connect(self._preview_music)
        buttons.addWidget(self.music_preview)
        buttons.addStretch(1)
        v.addLayout(buttons)
        self.music_vol = SliderRow("Громкость музыки:", 0, 100, int(self.settings.music_volume * 100),
                                   step=5, fmt=lambda value: f"{int(value)}%")
        self.music_vol.slider.valueChanged.connect(lambda _: self._save())
        v.addWidget(self.music_vol)
        self.narr_vol = SliderRow("Громкость голоса:", 0, 150, int(self.settings.narration_volume * 100),
                                  step=5, fmt=lambda value: f"{int(value)}%")
        self.narr_vol.slider.valueChanged.connect(lambda _: self._save())
        v.addWidget(self.narr_vol)
        lay.addWidget(card)
        lay.addStretch(1)

    def _on_voices(self, voices: list) -> None:
        self.voice_row.combo.clear()
        for voice_id, label in voices:
            self.voice_row.combo.addItem(label, voice_id)
        if not self.voice_row.set_current(self.settings.voice_id) and self.voice_row.combo.count():
            self.voice_row.combo.setCurrentIndex(0)
        self._save()

    def _refresh_voices(self) -> None:
        if self._prev_thread is not None and self._prev_thread.isRunning():
            return
        self.voice_row.combo.clear()
        self.voice_row.combo.addItem("Загружаю…", "…")
        self.voices_provider(self._on_voices, force=True)

    def _save(self) -> None:
        settings = self.settings
        voice_id = self.voice_row.current()
        if voice_id not in (None, "", "…"):
            settings.voice_id = voice_id
            settings.voice_label = self.voice_row.combo.currentText()
        settings.voice_rate = self.voice_rate.value() / 100.0
        settings.music_style = self.music_row.current() or settings.music_style
        settings.music_volume = self.music_vol.value() / 100.0
        settings.narration_volume = self.narr_vol.value() / 100.0
        settings.save()
        if self.on_changed:
            self.on_changed()

    def apply_settings(self) -> None:
        combos = [self.voice_row.combo, self.music_row.combo]
        sliders = [self.voice_rate.slider, self.music_vol.slider, self.narr_vol.slider]
        for widget in combos + sliders:
            widget.blockSignals(True)
        try:
            self.voice_row.set_current(self.settings.voice_id)
            self.music_row.set_current(self.settings.music_style)
            self.voice_rate.set_value(self.settings.voice_rate * 100)
            self.music_vol.set_value(self.settings.music_volume * 100)
            self.narr_vol.set_value(self.settings.narration_volume * 100)
        finally:
            for widget in combos + sliders:
                widget.blockSignals(False)

    def _preview_voice(self) -> None:
        if self._prev_thread is not None and self._prev_thread.isRunning():
            return
        self._save()
        voice_id = self.voice_row.current()
        if voice_id in (None, "", "…"):
            self.voice_status.setText("Дождитесь загрузки списка голосов.")
            return
        self.voice_status.setText("Синтезирую превью…")
        self.preview_btn.setEnabled(False)
        output = ensure_dir(app_data_dir() / "preview") / f"voice_{int(time.time() * 1000)}.mp3"
        text = "Привет! Это голос DozaAi. Измените темп и выберите понравившийся голос."
        self._prev_thread = PreviewVoiceWorker(text, output, voice_id, self.settings.voice_rate, self)
        self._prev_thread.done.connect(self._preview_voice_ready)
        self._prev_thread.finished.connect(self._preview_finished)
        self._prev_thread.start()

    def _preview_finished(self) -> None:
        self.preview_btn.setEnabled(True)

    def _preview_voice_ready(self, path: str, error: str) -> None:
        self.preview_btn.setEnabled(True)
        if error or not path:
            self.voice_status.setText(f"⚠ Превью недоступно: {error or 'нет файла'}")
            SoundManager.instance().error()
            return
        self.voice_status.setText("Играет превью…")
        self._play(path)

    def _preview_music(self) -> None:
        self._save()
        style = self.music_row.current()
        if style == "none":
            self.voice_status.setText("Музыка отключена.")
            return
        try:
            from ..engines.music import render_music
            from ..engines.video import save_wav

            self.voice_status.setText("Синтезирую музыкальный фрагмент…")
            data = render_music(style, 12.0, seed=int(time.time()) % 10000)
            output = ensure_dir(app_data_dir() / "preview") / "music_preview.wav"
            save_wav(output, data)
            self._play(str(output))
        except Exception as error:
            QMessageBox.warning(self, "DozaAi", f"Не удалось синтезировать музыку: {error}")

    def _play(self, path: str) -> None:
        self.player.setSource(QUrl.fromLocalFile(path))
        self.player.play()
        self.voice_status.setText("Играет превью…")

    def _on_player_error(self, error, error_string: str) -> None:
        if error != QMediaPlayer.Error.NoError:
            self.voice_status.setText(f"⚠ Ошибка воспроизведения: {error_string}")

    def shutdown(self) -> None:
        self.player.stop()
        if self._prev_thread is not None and self._prev_thread.isRunning():
            self._prev_thread.wait(5000)
