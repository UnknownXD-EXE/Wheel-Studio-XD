@echo off
setlocal
cd /d "%~dp0"
call setup.cmd || exit /b 1
".venv\Scripts\python.exe" -m PyInstaller --clean --noconfirm WheelStudio.spec || exit /b 1
start "" /wait "dist\WheelStudio.exe" --smoke
if errorlevel 1 exit /b 1
echo Single file built and smoke tested in dist.
if exist "%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe" (
    "%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe" WheelStudio.iss || exit /b 1
)
