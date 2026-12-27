"""Точка входа DozaAi: GUI и консольный смоук-тест ``--smoke``."""
from __future__ import annotations

import os
import sys
import time
from pathlib import Path

from . import __version__


def _configure_streams() -> None:
    """UTF-8 для русских логов; в windowed EXE stdout/stderr может быть None."""
    for name in ("stdout", "stderr"):
        stream = getattr(sys, name, None)
        if stream is None:
            setattr(sys, name, open(os.devnull, "w", encoding="utf-8"))
        elif hasattr(stream, "reconfigure"):
            try:
                stream.reconfigure(encoding="utf-8")
            except (OSError, ValueError):
                pass


def main(argv=None) -> int:
    _configure_streams()
    argv = list(sys.argv[1:] if argv is None else argv)
    # Смоук-тест специально не импортирует Qt: он проверяет реальный рендер
    # даже на серверах без графических системных библиотек.
    if "--smoke" in argv:
        return run_smoke()

    from PySide6.QtGui import QFont
    from PySide6.QtWidgets import QApplication

    from .theme import QSS

    app = QApplication(sys.argv)
    app.setApplicationName("DozaAi")
    app.setApplicationDisplayName("DozaAi")
    app.setApplicationVersion(__version__)
    app.setStyleSheet(QSS)
    app.setFont(QFont("Segoe UI" if sys.platform == "win32" else "DejaVu Sans", 10))

    if "--ui-smoke" in argv:
        return run_ui_smoke(app)

    from .ui.main_window import MainWindow

    window = MainWindow()
    window.show()
    return app.exec()


def run_smoke() -> int:
    """Полная офлайн-проверка: сцены → кадры → MP4 → музыка → микс."""
    from .config import Settings
    from .engines.generator import generate_video
    from .model import VideoSpec
    from .util import app_data_dir, ensure_dir

    out_dir = ensure_dir(app_data_dir() / "smoke")
    settings = Settings.load()
    settings.output_dir = str(out_dir)
    spec = VideoSpec(
        prompt="ночной неоновый город",
        style="cyberpunk",
        width=480,
        height=270,
        fps=12,
        duration=16,
        per_scene=4,
        seed=7,
        use_ai_scenario=False,
        image_engine="local",
        music_style="chill",
        voice_id="none",  # тест не зависит от наличия системного TTS-голоса
        music_volume=0.4,
        narration_volume=1.0,
        output_dir=str(out_dir),
        project_name="smoke_test",
        watermark=True,
    )
    print("[smoke] запуск офлайн-конвейера…", flush=True)
    started = time.time()
    try:
        path = generate_video(
            spec,
            progress=lambda stage, pct, msg: print(f"[smoke] {pct:3d}% {stage}: {msg}", flush=True),
            log=lambda msg: None,
        )
    except Exception as error:
        import traceback

        print(f"[smoke] FAIL за {time.time() - started:.1f} с: {error}", flush=True)
        traceback.print_exc()
        return 1
    output = Path(path)
    size = output.stat().st_size if output.exists() else 0
    elapsed = time.time() - started
    print(f"[smoke] OK за {elapsed:.1f} с: {output} ({size} байт)", flush=True)
    return 0 if size > 10000 else 1


def run_ui_smoke(app) -> int:
    """Создать все страницы, переключить их и сохранить скриншоты для CI."""
    import os

    from PySide6.QtCore import QTimer

    from .engines.scenario import local_scenes
    from .ui.main_window import MainWindow
    from .util import app_data_dir, ensure_dir

    output_dir = ensure_dir(Path(os.environ.get("DOZA_UI_SMOKE_DIR", str(app_data_dir() / "ui-smoke"))))
    window = MainWindow(load_voices=False)
    scenes = local_scenes("ночной неоновый город", "cyberpunk", 30, 7, 7)
    window.apply_scenes(scenes, True)
    window.scenes_page.rebuild()
    window.show()
    checks: list[bool] = []

    def capture(index: int, name: str) -> None:
        window._navigate(index)
        window.nav_buttons[index][0].setChecked(True)
        app.processEvents()
        path = output_dir / f"page_{index}_{name}.png"
        saved = window.grab().save(str(path))
        checks.append(bool(saved and path.exists() and path.stat().st_size > 1000))
        print(f"[ui-smoke] {name}: {path}", flush=True)

    pages = [(0, "home"), (1, "scenes"), (2, "audio"), (3, "settings")]
    for index, (page_index, name) in enumerate(pages):
        QTimer.singleShot(400 + index * 450, lambda p=page_index, n=name: capture(p, n))
    QTimer.singleShot(2300, app.quit)
    code = app.exec()
    window.close()
    return 0 if code == 0 and len(checks) == len(pages) and all(checks) else 1


if __name__ == "__main__":
    sys.exit(main())
