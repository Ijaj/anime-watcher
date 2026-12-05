# Windows installer

`anime-watcher.iss` is an [Inno Setup 6](https://jrsoftware.org/isinfo.php)
script that packages the Windows release build into a per-user installer:

```
anime-watcher-<version>-windows-x64-setup.exe
```

It installs to `%LOCALAPPDATA%\Programs\Anime Watcher` without administrator
rights, adds a Start menu entry, and offers an optional desktop shortcut.

## Build locally

1. Install Flutter 3.47.5 and Inno Setup 6 (`choco install innosetup` or the
   installer from jrsoftware.org). `iscc.exe` is usually at
   `C:\Program Files (x86)\Inno Setup 6\`.
2. From the repository root, build the app:

   ```
   flutter build windows --release
   ```

3. From the repository root, compile the installer. Pass absolute paths:

   ```
   iscc /DAppVersion=0.1.0 ^
        /DSourceDir=C:\path\to\anime-watcher\build\windows\x64\runner\Release ^
        /DOutputDir=C:\path\to\anime-watcher\dist ^
        packaging\windows\anime-watcher.iss
   ```

   The installer is written to
   `dist\anime-watcher-0.1.0-windows-x64-setup.exe`.

The script stops with a clear `#error` if `AppVersion`, `SourceDir` or
`OutputDir` is missing, or if `anime_watcher.exe` is not in `SourceDir`.

## Notes

- `AppVersion` is the release version without the `v` prefix and without the
  `+build` number from `pubspec.yaml` (for example `0.1.0`).
- The AppId is fixed (`{8E3B6B52-4C1D-4A57-9C55-2F6B1E0A7A31}`). Keep it the
  same in every release so upgrades replace the previous version.
- The installer is unsigned, so Windows SmartScreen will warn on first run.
