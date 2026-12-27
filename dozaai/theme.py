"""Тема оформления DozaAi: фирменный жёлтый дизайн."""
from __future__ import annotations

# Палитра
YELLOW = "#FFD60A"
YELLOW_DEEP = "#FFC400"
YELLOW_SOFT = "#FFE97A"
YELLOW_DIM = "#8a7400"
BG = "#0C0C0B"
BG2 = "#131311"
PANEL = "#171714"
CARD = "#1E1E1A"
CARD_HOVER = "#26261F"
BORDER = "#2C2C26"
TEXT = "#F6F1DE"
MUTED = "#9C967F"
DANGER = "#FF6B6B"
OK = "#7BE38B"

QSS = f"""
QWidget {{
    background-color: {BG};
    color: {TEXT};
    font-family: "Segoe UI", "DejaVu Sans", Arial, sans-serif;
    font-size: 14px;
}}
QMainWindow, QDialog {{
    background-color: {BG};
}}
QLabel {{
    background: transparent;
    color: {TEXT};
}}
QLabel#bigTitle {{
    font-size: 30px;
    font-weight: 800;
    color: {YELLOW};
}}
QLabel#pageTitle {{
    font-size: 22px;
    font-weight: 800;
    color: {TEXT};
}}
QLabel#muted {{
    color: {MUTED};
}}
QLabel#stageLabel {{
    color: {YELLOW};
    font-weight: 700;
    font-size: 14px;
}}
QLabel#statValue {{
    color: {YELLOW};
    font-weight: 800;
    font-size: 16px;
}}
QLabel#statKey {{
    color: {MUTED};
    font-size: 11px;
    text-transform: uppercase;
    letter-spacing: 1px;
}}

QFrame#card {{
    background-color: {CARD};
    border: 1px solid {BORDER};
    border-radius: 16px;
}}
QFrame#cardHover {{
    background-color: {CARD};
    border: 1px solid {BORDER};
    border-radius: 16px;
}}
QFrame#cardHover:hover {{
    border: 1px solid {YELLOW_DIM};
    background-color: {CARD_HOVER};
}}

QPushButton {{
    background-color: {CARD};
    color: {TEXT};
    border: 1px solid {BORDER};
    border-radius: 12px;
    padding: 9px 18px;
    font-weight: 600;
}}
QPushButton:hover {{
    border: 1px solid {YELLOW};
    color: {YELLOW_SOFT};
}}
QPushButton:pressed {{
    background-color: #2a2a22;
}}
QPushButton:disabled {{
    color: #5c584a;
    border-color: #24241f;
    background-color: #191916;
}}
QPushButton#primaryButton {{
    background: qlineargradient(x1:0, y1:0, x2:0, y2:1, stop:0 {YELLOW}, stop:1 {YELLOW_DEEP});
    color: #141414;
    border: none;
    border-radius: 14px;
    padding: 14px 26px;
    font-size: 16px;
    font-weight: 800;
}}
QPushButton#primaryButton:hover {{
    background: qlineargradient(x1:0, y1:0, x2:0, y2:1, stop:0 #ffe14d, stop:1 {YELLOW});
    color: #000000;
}}
QPushButton#primaryButton:pressed {{
    background: {YELLOW_DEEP};
}}
QPushButton#dangerButton {{
    background-color: #2a1518;
    color: {DANGER};
    border: 1px solid #4a1f24;
}}
QPushButton#dangerButton:hover {{
    border-color: {DANGER};
    color: #ffb0b0;
}}
QPushButton#ghostButton {{
    background: transparent;
    border: 1px solid {BORDER};
    color: {MUTED};
}}
QPushButton#ghostButton:hover {{
    color: {YELLOW};
    border-color: {YELLOW_DIM};
}}

QPushButton#navButton {{
    background: transparent;
    border: none;
    border-radius: 12px;
    padding: 12px 16px;
    text-align: left;
    color: {MUTED};
    font-size: 15px;
    font-weight: 600;
}}
QPushButton#navButton:hover {{
    background: {PANEL};
    color: {TEXT};
}}
QPushButton#navButton:checked {{
    background: {YELLOW};
    color: #141414;
    font-weight: 800;
}}

QPushButton#chip {{
    background-color: {PANEL};
    border: 1px solid {BORDER};
    border-radius: 999px;
    padding: 7px 16px;
    color: {MUTED};
    font-weight: 600;
    font-size: 13px;
}}
QPushButton#chip:hover {{
    border-color: {YELLOW_DIM};
    color: {TEXT};
}}
QPushButton#chip:checked {{
    background-color: {YELLOW};
    border-color: {YELLOW};
    color: #141414;
    font-weight: 800;
}}

QLineEdit, QTextEdit, QPlainTextEdit, QComboBox {{
    background-color: {PANEL};
    border: 1px solid {BORDER};
    border-radius: 12px;
    padding: 9px 12px;
    color: {TEXT};
    selection-background-color: {YELLOW};
    selection-color: #141414;
}}
QLineEdit:focus, QTextEdit:focus, QPlainTextEdit:focus, QComboBox:focus {{
    border: 1px solid {YELLOW};
}}
QComboBox::drop-down {{
    border: none;
    width: 26px;
}}
QComboBox QAbstractItemView {{
    background-color: {PANEL};
    border: 1px solid {BORDER};
    selection-background-color: {YELLOW};
    selection-color: #141414;
    outline: none;
}}

QSlider::groove:horizontal {{
    height: 6px;
    background: {PANEL};
    border-radius: 3px;
}}
QSlider::sub-page:horizontal {{
    background: {YELLOW};
    border-radius: 3px;
}}
QSlider::handle:horizontal {{
    background: {YELLOW};
    border: 2px solid #141414;
    width: 16px;
    height: 16px;
    margin: -6px 0;
    border-radius: 9px;
}}
QSlider::handle:horizontal:hover {{
    background: {YELLOW_SOFT};
    width: 18px;
    height: 18px;
    margin: -7px 0;
    border-radius: 10px;
}}

QProgressBar {{
    background-color: {PANEL};
    border: 1px solid {BORDER};
    border-radius: 10px;
    height: 22px;
    text-align: center;
    color: {TEXT};
    font-weight: 700;
}}
QProgressBar::chunk {{
    background: qlineargradient(x1:0, y1:0, x2:1, y2:0, stop:0 {YELLOW_DEEP}, stop:1 {YELLOW});
    border-radius: 9px;
}}

QScrollBar:vertical {{
    background: {BG};
    width: 10px;
    margin: 0;
    border-radius: 5px;
}}
QScrollBar::handle:vertical {{
    background: {BORDER};
    min-height: 30px;
    border-radius: 5px;
}}
QScrollBar::handle:vertical:hover {{
    background: {YELLOW_DIM};
}}
QScrollBar::add-line:vertical, QScrollBar::sub-line:vertical {{
    height: 0;
}}
QScrollBar:horizontal {{
    background: {BG};
    height: 10px;
    margin: 0;
    border-radius: 5px;
}}
QScrollBar::handle:horizontal {{
    background: {BORDER};
    min-width: 30px;
    border-radius: 5px;
}}
QScrollBar::add-line:horizontal, QScrollBar::sub-line:horizontal {{
    width: 0;
}}

QListWidget {{
    background-color: {PANEL};
    border: 1px solid {BORDER};
    border-radius: 12px;
    outline: none;
    padding: 6px;
}}
QListWidget::item {{
    border-radius: 8px;
    padding: 8px 10px;
}}
QListWidget::item:selected {{
    background: {YELLOW};
    color: #141414;
}}
QListWidget::item:hover {{
    background: {CARD};
}}

QCheckBox {{
    spacing: 8px;
    color: {TEXT};
}}
QCheckBox::indicator {{
    width: 18px;
    height: 18px;
    border: 1px solid {BORDER};
    border-radius: 6px;
    background: {PANEL};
}}
QCheckBox::indicator:checked {{
    background: {YELLOW};
    border-color: {YELLOW};
}}

QToolTip {{
    background: {PANEL};
    color: {TEXT};
    border: 1px solid {YELLOW_DIM};
    border-radius: 8px;
    padding: 6px 10px;
}}

QMessageBox {{
    background: {BG2};
}}
"""
