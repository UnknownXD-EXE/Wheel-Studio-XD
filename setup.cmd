@echo off
setlocal
cd /d "%~dp0"
set VGAMEPAD_SKIP_VIGEMBUS_INSTALL=true
if not exist ".venv\Scripts\python.exe" (
  python -m venv .venv || exit /b 1
)
".venv\Scripts\python.exe" -m pip install -r requirements.txt || exit /b 1
".venv\Scripts\python.exe" -m unittest discover -v || exit /b 1
".venv\Scripts\python.exe" tests\gui_check.py || exit /b 1
".venv\Scripts\python.exe" main.py --smoke || exit /b 1
echo Setup passed. Run launch.cmd
