"""Страница «Сцены»: редактор раскадровки (заголовки, описания, текст диктора)."""
from __future__ import annotations

import copy
from typing import Callable, List, Optional

from PySide6.QtWidgets import (
    QDoubleSpinBox,
    QFrame,
    QGridLayout,
    QHBoxLayout,
    QLabel,
    QLineEdit,
    QMessageBox,
    QScrollArea,
    QTextEdit,
    QVBoxLayout,
    QWidget,
)

from ..model import Scene
from ..sounds import SoundManager
from .widgets import Card, HoverButton, SectionTitle


class ScenesPage(QWidget):
    def __init__(self, get_scenes: Callable[[], List[Scene]],
                 apply_scenes: Callable[[List[Scene], bool], None],
                 regenerate: Callable[[], None],
                 parent: Optional[QWidget] = None) -> None:
        super().__init__(parent)
        self.get_scenes = get_scenes
        self.apply_scenes = apply_scenes
        self.regenerate = regenerate
        self._rows: List[dict] = []
        self._build_ui()
        self.rebuild()

    def _build_ui(self) -> None:
        root = QVBoxLayout(self)
        root.setContentsMargins(22, 18, 22, 18)
        root.setSpacing(14)

        card = Card()
        v = QVBoxLayout(card)
        v.addWidget(SectionTitle("Раскадровка"))
        info = QLabel(
            "Сцены создаются автоматически: локальным шаблонизатором или ИИ-сценаристом Pollinations "
            "(включается в «Настройки»). Поправьте заголовки, кадры или текст диктора и нажмите «Применить правки»."
        )
        info.setObjectName("muted")
        info.setWordWrap(True)
        v.addWidget(info)
        btns = QHBoxLayout()
        self.regen_btn = HoverButton("Пересобрать сцены", scale=1.04)
        self.regen_btn.clicked.connect(self._on_regen)
        self.apply_btn = HoverButton("Применить правки", scale=1.04)
        self.apply_btn.clicked.connect(self._on_apply)
        btns.addWidget(self.regen_btn)
        btns.addWidget(self.apply_btn)
        btns.addStretch(1)
        v.addLayout(btns)
        root.addWidget(card)

        scroll = QScrollArea()
        scroll.setWidgetResizable(True)
        scroll.setFrameShape(QFrame.Shape.NoFrame)
        self.inner = QWidget()
        self.list = QVBoxLayout(self.inner)
        self.list.setContentsMargins(0, 0, 0, 0)
        self.list.setSpacing(10)
        scroll.setWidget(self.inner)
        root.addWidget(scroll, 1)

    # ------------------------------------------------------------------
    def rebuild(self) -> None:
        while self.list.count():
            item = self.list.takeAt(0)
            w = item.widget()
            if w is not None:
                w.deleteLater()
        self._rows.clear()
        for sc in self.get_scenes():
            self._add_row(sc)
        self.list.addStretch(1)

    def _add_row(self, sc: Scene) -> None:
        # Виджеты редактируют копию; оригинал меняется только по «Применить правки».
        sc = copy.deepcopy(sc)
        card = Card()
        v = QVBoxLayout(card)
        head = QHBoxLayout()
        title = QLabel(f"Сцена {sc.index + 1:02d}")
        title.setStyleSheet("font-weight:800; color:#FFD60A; font-size:15px;")
        head.addWidget(title)
        head.addStretch(1)
        dur = QDoubleSpinBox()
        dur.setRange(2.0, 30.0)
        dur.setSingleStep(1.0)
        dur.setSuffix(" с")
        dur.setValue(sc.duration)
        dur.valueChanged.connect(lambda val, s=sc: setattr(s, "duration", round(val, 1)))
        head.addWidget(QLabel("длительность:"))
        head.addWidget(dur)
        v.addLayout(head)

        row = QGridLayout()
        row.setVerticalSpacing(6)
        le_title = QLineEdit(sc.title)
        le_title.textChanged.connect(lambda t, s=sc: setattr(s, "title", t))
        row.addWidget(QLabel("Заголовок:"), 0, 0)
        row.addWidget(le_title, 0, 1)
        le_visual = QLineEdit(sc.visual_ru)
        le_visual.textChanged.connect(lambda t, s=sc: setattr(s, "visual_ru", t))
        row.addWidget(QLabel("Кадр (RU):"), 1, 0)
        row.addWidget(le_visual, 1, 1)
        v.addLayout(row)

        te = QTextEdit(sc.narration)
        te.setFixedHeight(54)
        te.textChanged.connect(lambda s=sc, w=te: setattr(s, "narration", w.toPlainText()))
        v.addWidget(QLabel("Текст диктора:"))
        v.addWidget(te)
        self.list.addWidget(card)
        self._rows.append({"scene": sc})

    # ------------------------------------------------------------------
    def _on_regen(self) -> None:
        SoundManager.instance().start()
        self.regen_btn.setEnabled(False)
        self.regen_btn.setText("Пересборка…")
        try:
            self.regenerate()
        finally:
            self.regen_btn.setEnabled(True)
            self.regen_btn.setText("Пересобрать сцены")

    def _on_apply(self) -> None:
        scenes = [r["scene"] for r in self._rows]
        self.apply_scenes(scenes, True)
        QMessageBox.information(self, "DozaAi", "Правки сцен применены — они попадут в следующую генерацию.")
        SoundManager.instance().success()
