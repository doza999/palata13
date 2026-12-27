#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PYTHONUTF8=1
export PYTHONIOENCODING=utf-8
PYTHON="${PYTHON:-python3}"
if [[ ! -x .venv-build/bin/python ]]; then
  "$PYTHON" -m venv .venv-build
fi
.venv-build/bin/python -m pip install --upgrade pip
.venv-build/bin/python -m pip install -r requirements-dev.txt
.venv-build/bin/python tools/make_assets.py
.venv-build/bin/python -m ruff check dozaai main.py tools --select F,E9
.venv-build/bin/python -m pytest -q
.venv-build/bin/python main.py --smoke
.venv-build/bin/python -m PyInstaller --noconfirm --clean build/DozaAi.spec
echo "Готово: $(pwd)/dist/DozaAi"
echo "Для запуска Linux-нужны системные библиотеки Qt (libGL, EGL, xkbcommon и др.)."
