# -*- mode: python ; coding: utf-8 -*-
from pathlib import Path
from importlib.util import find_spec
import struct

from PyInstaller.utils.win32 import versioninfo as vi
from studio import __version__

root = Path(SPECPATH)
installer = (root/"WheelStudio.iss").read_text(encoding="utf8")
if "AppVersion="+__version__ not in installer.splitlines():
    raise RuntimeError("Set the same version in WheelStudio.iss and studio/__init__.py")
version_tuple = tuple(map(int, __version__.split("."))) + (0,)
metadata = {
    "FileDescription": "Wheel Studio for Windows",
    "FileVersion": __version__,
    "OriginalFilename": "WheelStudio.exe",
    "ProductName": "Wheel Studio",
    "ProductVersion": __version__,
}
version = vi.VSVersionInfo(
    ffi=vi.FixedFileInfo(filevers=version_tuple, prodvers=version_tuple, fileType=1),
    kids=[
        vi.StringFileInfo([vi.StringTable("040904B0", [
            vi.StringStruct(k, v) for k, v in metadata.items()
        ])]),
        vi.VarFileInfo([vi.VarStruct("Translation", [1033, 1200])]),
    ],
)
if struct.calcsize("P") != 8:
    raise RuntimeError("Build with 64-bit Python")

def device_library(pkg, subdir, name):
    folder = Path(find_spec(pkg).origin).parent / subdir
    dll = folder / name
    if not dll.is_file():
        raise FileNotFoundError(dll)
    return (str(dll), pkg+"/"+subdir)

a = Analysis([str(root/"main.py")],
    pathex=[str(root)],
    binaries=[device_library("vgamepad","win/vigem/client/x64","ViGEmClient.dll"),
              device_library("pyvjoy","utils/x64","vJoyInterface.dll")],
    datas=[(str(root/"qml"),"qml"),(str(root/"WheelStudio.ico"),".")],
    hiddenimports=["PySide6.QtQuickControls2","PySide6.QtQuick","PySide6.QtMultimedia",
                   "serial.tools.list_ports_windows","vgamepad.win.virtual_gamepad","pyvjoy._sdk"],
    excludes=["tkinter","PyQt5","PyQt6","PySide2","numpy","matplotlib"],
    noarchive=False)
# The broad Qt QML hook collects optional plug-ins for the entire installed SDK.
# No browser, PDF renderer or 3D scene is loaded by this application.
def required(row):
    p = row[0].lower().replace("\\","/")
    if p.startswith("pyvjoy/utils/x86/"):
        return False
    if p.startswith("pyside6/") and any(s in p for s in (
        "webengine", "webview", "qt6pdf", "qtpdf", "qt6quick3d", "qtquick3d",
        "qt63d", "qt3d/", "qt6graphs", "qtgraphs/", "qt6datavisualization",
        "qtdatavisualization/", "qt6virtualkeyboard","virtualkeyboard/",
        "qt6charts","qtcharts/","qtquick/pdf/")):
        return False
    return True

a.binaries = [item for item in a.binaries if required(item)]
a.datas = [item for item in a.datas if required(item)]
pyz = PYZ(a.pure)
exe = EXE(pyz, a.scripts, a.binaries, a.datas, [],
          name="WheelStudio", version=version, icon=str(root/"WheelStudio.ico"), debug=False, strip=False, upx=False, console=False,
          disable_windowed_traceback=False, uac_admin=False)
