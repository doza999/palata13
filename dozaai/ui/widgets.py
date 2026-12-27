"""Виджеты DozaAi: кнопки с плавным увеличением при наведении, карточки, слайдеры, чипы."""
from __future__ import annotations

from typing import Callable, Optional

from PySide6.QtCore import QAbstractAnimation, QEasingCurve, QPropertyAnimation, QRect, Qt
from PySide6.QtGui import QCursor
from PySide6.QtWidgets import (
    QCheckBox,
    QComboBox,
    QFrame,
    QHBoxLayout,
    QLabel,
    QListWidget,
    QProgressBar,
    QPushButton,
    QSlider,
    QVBoxLayout,
    QWidget,
)

from ..sounds import SoundManager

# Глобальный переключатель эффекта «кнопки увеличиваются при наведении»
HOVER_SCALE_ENABLED = True


class HoverButton(QPushButton):
    """Кнопка, которая плавно увеличивается при наведении курсора.

    Масштабируется за счёт анимации geometry вокруг центра, при нажатии —
    слегка «прижимается». Издает звук клика (и наведения, если включён).
    """

    def __init__(self, text: str = "", parent: Optional[QWidget] = None, scale: float = 1.06) -> None:
        super().__init__(text, parent)
        self._hover_scale = scale
        self._base: Optional[QRect] = None
        self._hovered = False
        self._anim = QPropertyAnimation(self, b"geometry", self)
        self._anim.setDuration(150)
        self._anim.setEasingCurve(QEasingCurve.Type.OutCubic)
        self._press_anim = QPropertyAnimation(self, b"geometry", self)
        self._press_anim.setDuration(90)
        self._press_anim.setEasingCurve(QEasingCurve.Type.OutQuad)
        self.setCursor(QCursor(Qt.CursorShape.PointingHandCursor))
        self.clicked.connect(lambda: SoundManager.instance().click())

    # ------------------------------------------------------------------
    def _scaled_rect(self, scale: float) -> QRect:
        r = self._base if self._base is not None else self.geometry()
        if scale <= 0.0001 or scale == 1.0:
            return r
        dw = r.width() * (scale - 1.0) / 2.0
        dh = r.height() * (scale - 1.0) / 2.0
        return QRect(int(r.x() - dw), int(r.y() - dh), int(r.width() + 2 * dw), int(r.height() + 2 * dh))

    def _animate_to(self, rect: QRect) -> None:
        self._anim.stop()
        self._press_anim.stop()
        self._anim.setStartValue(self.geometry())
        self._anim.setEndValue(rect)
        self._anim.start()

    # ------------------------------------------------------------------
    def enterEvent(self, event) -> None:  # noqa: N802
        super().enterEvent(event)
        SoundManager.instance().hover()
        self._hovered = True
        self.raise_()
        if self._base is None:
            self._base = self.geometry()
        try:
            if self.isEnabled() and HOVER_SCALE_ENABLED:
                self._animate_to(self._scaled_rect(self._hover_scale))
        except Exception:
            pass

    def leaveEvent(self, event) -> None:  # noqa: N802
        super().leaveEvent(event)
        self._hovered = False
        try:
            self._animate_to(self._base if self._base is not None else self.geometry())
        except Exception:
            pass

    def mousePressEvent(self, event) -> None:  # noqa: N802
        super().mousePressEvent(event)
        try:
            self._press_anim.stop()
            self._anim.stop()
            self._press_anim.setStartValue(self.geometry())
            self._press_anim.setEndValue(self._scaled_rect(0.97))
            self._press_anim.start()
        except Exception:
            pass

    def mouseReleaseEvent(self, event) -> None:  # noqa: N802
        super().mouseReleaseEvent(event)
        try:
            under = self.underMouse()
            self._animate_to(self._scaled_rect(self._hover_scale if under else 1.0))
        except Exception:
            pass

    def resizeEvent(self, event) -> None:  # noqa: N802
        super().resizeEvent(event)
        # layout впервые (или после ресайза окна) расставил кнопку — запоминаем базу
        running = self._anim.state() == QAbstractAnimation.State.Running or \
            self._press_anim.state() == QAbstractAnimation.State.Running
        if not self._hovered and not running:
            self._base = self.geometry()


class Chip(HoverButton):
    """Переключаемый чип стиля с теми же анимацией и звуком, что у кнопок."""

    def __init__(self, text: str, parent: Optional[QWidget] = None) -> None:
        super().__init__(text, parent, scale=1.045)
        self.setObjectName("chip")
        self.setCheckable(True)


class Card(QFrame):
    def __init__(self, parent: Optional[QWidget] = None, hover: bool = False) -> None:
        super().__init__(parent)
        self.setObjectName("cardHover" if hover else "card")


class SliderRow(QWidget):
    def __init__(self, label: str, lo: float, hi: float, value: float, step: float = 1.0,
                 fmt: Callable[[float], str] = lambda v: str(int(v)), parent: Optional[QWidget] = None) -> None:
        super().__init__(parent)
        lay = QHBoxLayout(self)
        lay.setContentsMargins(0, 4, 0, 4)
        self.label = QLabel(label)
        self.label.setMinimumWidth(170)
        self.slider = QSlider(Qt.Orientation.Horizontal)
        self.val_label = QLabel(fmt(value))
        self.val_label.setMinimumWidth(86)
        self.val_label.setAlignment(Qt.AlignmentFlag.AlignRight | Qt.AlignmentFlag.AlignVCenter)
        self.fmt = fmt
        self.step = step
        self.slider.setMinimum(int(lo / step))
        self.slider.setMaximum(int(hi / step))
        self.slider.setValue(int(value / step))
        self.slider.valueChanged.connect(self._on_change)
        lay.addWidget(self.label)
        lay.addWidget(self.slider, 1)
        lay.addWidget(self.val_label)

    def _on_change(self, v: int) -> None:
        val = v * self.step
        self.val_label.setText(self.fmt(val))

    def value(self) -> float:
        return self.slider.value() * self.step

    def set_value(self, v: float) -> None:
        self.slider.setValue(int(round(v / self.step)))
        self._on_change(self.slider.value())


class SelectRow(QWidget):
    def __init__(self, label: str, items: list, parent: Optional[QWidget] = None, width: int = 230) -> None:
        super().__init__(parent)
        lay = QHBoxLayout(self)
        lay.setContentsMargins(0, 4, 0, 4)
        self.label = QLabel(label)
        self.label.setMinimumWidth(170)
        self.combo = QComboBox()
        for it in items:
            if isinstance(it, tuple):
                self.combo.addItem(str(it[1]), it[0])
            else:
                self.combo.addItem(str(it), it)
        self.combo.setMinimumWidth(width)
        lay.addWidget(self.label)
        lay.addWidget(self.combo, 1)

    def current(self):
        return self.combo.currentData()

    def set_current(self, value) -> bool:
        idx = self.combo.findData(value)
        if idx >= 0:
            self.combo.setCurrentIndex(idx)
            return True
        return False


class ToggleRow(QWidget):
    def __init__(self, label: str, checked: bool = False, parent: Optional[QWidget] = None,
                 tooltip: str = "") -> None:
        super().__init__(parent)
        lay = QHBoxLayout(self)
        lay.setContentsMargins(0, 4, 0, 4)
        self.check = QCheckBox(label)
        self.check.setChecked(checked)
        if tooltip:
            self.check.setToolTip(tooltip)
        lay.addWidget(self.check)
        lay.addStretch(1)

    def is_checked(self) -> bool:
        return self.check.isChecked()

    def set_checked(self, v: bool) -> None:
        self.check.setChecked(v)


class NavButton(HoverButton):
    def __init__(self, text: str, parent: Optional[QWidget] = None) -> None:
        super().__init__(text, parent, scale=1.035)
        self.setCheckable(True)
        self.setObjectName("navButton")


class LogView(QListWidget):
    def __init__(self, parent: Optional[QWidget] = None, max_items: int = 300) -> None:
        super().__init__(parent)
        self._max = max_items

    def add(self, text: str) -> None:
        self.addItem(text)
        if self.count() > self._max:
            self.takeItem(0)
        self.scrollToBottom()


class StageProgress(QWidget):
    """Прогресс генерации: этап, полоса, статус."""

    def __init__(self, parent: Optional[QWidget] = None) -> None:
        super().__init__(parent)
        lay = QVBoxLayout(self)
        lay.setContentsMargins(0, 0, 0, 0)
        top = QHBoxLayout()
        self.stage = QLabel("Готов к работе")
        self.stage.setObjectName("stageLabel")
        self.pct = QLabel("0%")
        self.pct.setObjectName("statValue")
        top.addWidget(self.stage)
        top.addStretch(1)
        top.addWidget(self.pct)
        self.bar = QProgressBar()
        self.bar.setValue(0)
        self.status = QLabel("Заполните промпт и нажмите «Сгенерировать видео»")
        self.status.setObjectName("muted")
        self.status.setWordWrap(True)
        lay.addLayout(top)
        lay.addWidget(self.bar)
        lay.addWidget(self.status)

    def set_stage(self, stage: str, pct: int, msg: str) -> None:
        self.stage.setText(stage)
        self.bar.setValue(pct)
        self.pct.setText(f"{pct}%")
        self.status.setText(msg)


class SectionTitle(QLabel):
    def __init__(self, text: str, parent: Optional[QWidget] = None) -> None:
        super().__init__(text, parent)
        self.setStyleSheet("font-size:16px; font-weight:800; color:#FFD60A; margin-top:10px;")


class StatBadge(QWidget):
    def __init__(self, key: str, value: str, parent: Optional[QWidget] = None) -> None:
        super().__init__(parent)
        lay = QVBoxLayout(self)
        lay.setContentsMargins(0, 0, 0, 0)
        v = QLabel(value)
        v.setObjectName("statValue")
        k = QLabel(key)
        k.setObjectName("statKey")
        lay.addWidget(v)
        lay.addWidget(k)
