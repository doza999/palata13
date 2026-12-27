@echo off
setlocal
cd /d "%~dp0.."
set PYTHONUTF8=1
set PYTHONIOENCODING=utf-8
title DozaAi — сборка Windows

where py >nul 2>nul
if errorlevel 1 (
    echo Не найден Python Launcher. Установите Python 3.11 x64 с python.org.
    pause
    exit /b 1
)

if not exist ".venv-build\Scripts\python.exe" (
    py -3.11 -m venv .venv-build
    if errorlevel 1 goto :error
)
call ".venv-build\Scripts\activate.bat"
python -m pip install --upgrade pip
python -m pip install -r requirements-dev.txt
if errorlevel 1 goto :error

python tools\make_assets.py
if errorlevel 1 goto :error
python -m ruff check dozaai main.py tools --select F,E9
if errorlevel 1 goto :error
python -m pytest -q
if errorlevel 1 goto :error
python main.py --smoke
if errorlevel 1 goto :error
python -m PyInstaller --noconfirm --clean build\DozaAi.spec
if errorlevel 1 goto :error

echo.
echo ГОТОВО: %CD%\dist\DozaAi.exe
pause
exit /b 0

:error
echo.
echo СБОРКА ПРЕРВАНА. Прочитайте последнюю ошибку выше.
pause
exit /b 1
