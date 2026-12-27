# -*- mode: python ; coding: utf-8 -*-
"""Однофайловая сборка DozaAi для Windows (и проверки на Linux/macOS)."""
from pathlib import Path

from PyInstaller.utils.hooks import collect_data_files

# SPECPATH — каталог, содержащий этот spec (в нашем случае <repo>/build).
ROOT = Path(SPECPATH).resolve().parent

datas = [(str(ROOT / "assets"), "assets")]
# Явно включаем FFmpeg: он нужен для MP4, AAC, MP3 и изменения темпа озвучки.
datas += collect_data_files("imageio_ffmpeg", subdir="binaries")

hiddenimports = [
    "imageio_ffmpeg",
    "imageio_ffmpeg.binaries",
    "PySide6.QtMultimedia",
    "pyttsx3.drivers",
    "pyttsx3.drivers.dummy",
    "pyttsx3.drivers.sapi5",
    "pyttsx3.drivers.espeak",
]

a = Analysis(
    [str(ROOT / "main.py")],
    pathex=[str(ROOT)],
    binaries=[],
    datas=datas,
    hiddenimports=hiddenimports,
    hookspath=[],
    hooksconfig={},
    runtime_hooks=[],
    excludes=["tkinter", "matplotlib", "scipy"],
    noarchive=False,
    optimize=1,
)
pyz = PYZ(a.pure)

exe = EXE(
    pyz,
    a.scripts,
    a.binaries,
    a.datas,
    [],
    name="DozaAi",
    debug=False,
    bootloader_ignore_signals=False,
    strip=False,
    upx=False,
    console=False,
    disable_windowed_traceback=False,
    argv_emulation=False,
    icon=str(ROOT / "assets" / "icon.ico"),
)
