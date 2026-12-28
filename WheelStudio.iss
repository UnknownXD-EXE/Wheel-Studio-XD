[Setup]
AppId={{E6199BBC-965D-4B23-9135-9161A7F8AAC2}
AppName=Wheel Studio
AppVersion=3.0.0
VersionInfoVersion=3.0.0.0
VersionInfoProductName=Wheel Studio
AppPublisher=UnknownXD-EXE
AppPublisherURL=https://github.com/UnknownXD-EXE/HomeMade-Sim-Racing-Control-App
AppSupportURL=https://github.com/UnknownXD-EXE/HomeMade-Sim-Racing-Control-App/issues
AppUpdatesURL=https://github.com/UnknownXD-EXE/HomeMade-Sim-Racing-Control-App/releases/latest
DefaultDirName={localappdata}\Programs\Wheel Studio
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
OutputDir=dist
OutputBaseFilename=WheelStudioSetup
Compression=lzma2
SolidCompression=yes
UninstallDisplayIcon={app}\WheelStudio.exe
WizardStyle=modern
SetupIconFile=WheelStudio.ico

[Files]
Source: "dist\WheelStudio.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "README.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "docs\*"; DestDir: "{app}\docs"; Flags: ignoreversion recursesubdirs
Source: "firmware\WheelStudio\WheelStudio.ino"; DestDir: "{app}\firmware\WheelStudio"; Flags: ignoreversion
Source: "examples\*.json"; DestDir: "{app}\examples"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\Wheel Studio"; Filename: "{app}\WheelStudio.exe"
