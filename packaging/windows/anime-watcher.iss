; Inno Setup 6 script for Anime Watcher (Windows x64, per-user install).
;
; Build (from the repository root, after `flutter build windows --release`):
;   iscc /DAppVersion=0.1.0 ^
;        /DSourceDir=C:\path\to\repo\build\windows\x64\runner\Release ^
;        /DOutputDir=C:\path\to\repo\dist ^
;        packaging\windows\anime-watcher.iss
;
; Output: <OutputDir>\anime-watcher-<AppVersion>-windows-x64-setup.exe
;
; Relative paths below are resolved against this script's folder.

#ifndef AppVersion
  #error "AppVersion is not defined. Pass /DAppVersion=<version> to iscc (for example /DAppVersion=0.1.0)."
#endif
#ifndef SourceDir
  #error "SourceDir is not defined. Pass /DSourceDir=<path to build\windows\x64\runner\Release> to iscc."
#endif
#ifndef OutputDir
  #error "OutputDir is not defined. Pass /DOutputDir=<folder for the installer> to iscc."
#endif
#if !FileExists(AddBackslash(SourceDir) + "anime_watcher.exe")
  #error "anime_watcher.exe was not found in SourceDir. Build the app first with flutter build windows --release."
#endif

#define MyAppName "Anime Watcher"
#define MyAppExeName "anime_watcher.exe"
#define MyAppPublisher "Ijaj"

[Setup]
; The braces are doubled because Inno treats a single "{" as the start of a constant.
AppId={{8E3B6B52-4C1D-4A57-9C55-2F6B1E0A7A31}
AppName={#MyAppName}
AppVersion={#AppVersion}
AppPublisher={#MyAppPublisher}
AppCopyright=Copyright 2026 Ijaj. Licensed under the Apache License 2.0.
; Per-user install: no administrator rights needed.
PrivilegesRequired=lowest
DefaultDirName={localappdata}\Programs\{#MyAppName}
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes
; 64-bit only.
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir={#OutputDir}
OutputBaseFilename=anime-watcher-{#AppVersion}-windows-x64-setup
SetupIconFile=..\..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#MyAppExeName}
UninstallDisplayName={#MyAppName}
LicenseFile=..\..\LICENSE
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
; Ask to close a running copy (for example during an upgrade) so its files can be replaced.
CloseApplications=yes

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; GroupDescription: "Additional shortcuts:"; Flags: unchecked

[Files]
; Everything produced by flutter build windows --release (exe, DLLs, data folder).
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon
