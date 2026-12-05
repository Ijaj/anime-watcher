# Release plan — Anime Watcher v0.1.0

Target: the first public release, published as a GitHub release with
downloadable builds for **Linux** (tarball + `install.sh`) and **Windows**
(installer + portable zip).

Status legend: ✅ done · 🚧 in progress · ⬜ not started

---

## Decisions

| # | Decision | Choice |
|---|---|---|
| D1 | License | **Apache-2.0** |
| D2 | First version | **0.1.0** (`pubspec.yaml` → `0.1.0+1`) |
| D3 | Application ID | **`io.github.ijaj.AnimeWatcher`** (replaces `com.example.anime_watcher`) |
| D4 | MyAnimeList client ID | **No built-in ID.** Each user pastes their own client ID into Settings; it is stored locally (the `settings` table in `anime_watcher.db`). |
| D5 | Platforms in v0.1.0 | **Linux and Windows** |

---

## Phase 1 — Cleanup and identity ⬜

1. ⬜ **Remove unused assets.** Delete `assets/testvideo.mp4`,
   `assets/testvideo_encrypt.mp4`, `assets/eleisure.cer`,
   `assets/example_subtitles.srt`, `assets/purple_dark.json` (none are
   referenced from `lib/` or `test/`). In `pubspec.yaml`, list only
   `assets/logo.png` instead of the whole `assets/` folder. Saves ~5 MB per
   build.
2. ⬜ **Version and description.** `pubspec.yaml`: `version: 0.1.0+1`, and a
   real description (e.g. "Track and play the anime you already have on
   disk").
3. ⬜ **Application ID and names (D3).**
   - `linux/CMakeLists.txt`: `APPLICATION_ID` → `io.github.ijaj.AnimeWatcher`.
   - `linux/my_application.cc`: window title `"anime_watcher"` → `"Anime Watcher"`.
   - `windows/runner/main.cpp`: window title `L"anime_watcher"` → `L"Anime Watcher"`.
   - `windows/runner/Runner.rc`: CompanyName, FileDescription, ProductName and
     LegalCopyright (currently `com.example` / "Copyright (C) 2024
     com.example") → real values.
   - Note: the app-support directory (where the database lives) can depend on
     the ID. No one has installed a release yet, so nothing needs migrating,
     but check where the database ends up after the change.
4. ⬜ **Launcher icon on Wayland.** Rename
   `packaging/linux/anime-watcher.desktop` →
   `packaging/linux/io.github.ijaj.AnimeWatcher.desktop` and set
   `StartupWMClass=io.github.ijaj.AnimeWatcher`, so the window is matched to
   its launcher and icon. Update `install.sh` / `uninstall.sh` to match.
5. ⬜ **Fix the icon in tarball installs.** `install.sh` copies the icon from
   `../../assets/logo.png`, which only exists in a source checkout. Copy it
   from `$BUNDLE_DIR/data/flutter_assets/assets/logo.png` instead (exists in
   both layouts). Drop the `sed` on the `.desktop` file, which changes nothing.
6. ⬜ **License (D1).** Add `LICENSE` (Apache-2.0 full text) and a `NOTICE`
   file with the copyright line; add a License section to the README. Fill
   the Windows `LegalCopyright` to match.
7. ⬜ **Docs.** README: "Known limitations" (anime only, needs your own MAL
   client ID), Windows install instructions, license. ROADMAP: remove the
   now-settled "toolchain floor" item (SDK minimum is Dart 3.11). Add
   `CHANGELOG.md` with a v0.1.0 entry.

**Done when:** CI is green and a release build contains no test files.

## Phase 2 — MyAnimeList client ID handled by the user (D4) ⬜

The Settings page already has a client-ID field, saved locally via
`LibraryRepository.setMalClientId`. What changes:

1. ⬜ **Remove the built-in ID.** In `lib/config.dart`, `MAL_CLIENT_ID`
   defaults to an empty string (`--dart-define` stays available for
   development). `LibraryRepository.malClientId()` returns null / empty when
   nothing is set.
2. ⬜ **Settings page wording.** Replace "Using the built-in client ID" with
   "No client ID set — metadata lookup is off"; add short instructions and a
   link to create one (myanimelist.net → Account Settings → API → Create ID,
   app type "other"). Paste field, Save and Clear remain.
3. ⬜ **Without an ID, the app still works.** Every MAL call
   (add dialog, bulk import, cover download) checks for an ID first. With
   none, the add dialog shows "Add a MyAnimeList client ID in Settings to
   fetch covers and details" with a button to Settings, and still allows
   "add without metadata". Bulk import offers "add all without metadata".
   No requests are sent with an empty header.
4. ⬜ **First-run hint.** When the library is empty and no ID is set, the
   home view shows a one-line banner pointing to Settings.
5. ⬜ **Invalid ID.** A 401/403 from MAL shows "Your MyAnimeList client ID
   was rejected — check it in Settings" instead of a generic error.
6. ⬜ **Tests.** Repository: no ID → empty; save / clear round-trip. Widget:
   add dialog with no ID shows the Settings prompt and still adds without
   metadata. MalClient: 401 maps to the "rejected" error.

**Done when:** a fresh install can add and play a show with no client ID,
and adding an ID in Settings makes matching work without restarting.

## Phase 3 — Windows build ⬜

Windows has never been built, so this phase starts by finding out what breaks.

1. ⬜ **CI build job** on `windows-latest`: `flutter pub get`,
   `flutter test`, `flutter build windows --release`. Fix whatever fails
   (likely candidates: sqflite FFI init paths, file-picker, acrylic window).
2. ⬜ **mpv DLLs.** `media_kit_libs_video` should place `libmpv-2.dll` next
   to the exe; confirm it's in `build\windows\x64\runner\Release\`.
3. ⬜ **SQLite on Windows.** Confirm `sqflite_common_ffi` finds
   `sqlite3.dll` in the release folder; bundle it if not (e.g. the
   `sqlite3_flutter_libs` package).
4. ⬜ **Installer.** Use **Inno Setup**, script in
   `packaging/windows/anime-watcher.iss`: per-user install to
   `%LOCALAPPDATA%\Programs\Anime Watcher`, Start-menu shortcut, uninstaller,
   app icon. Inno Setup is used instead of MSIX because MSIX packages must be
   code-signed to install, while an unsigned `.exe` installer only triggers a
   SmartScreen warning.
5. ⬜ **Portable zip** of the Release folder, for users who don't want an
   installer.
6. ⬜ **Icon.** Regenerate `windows/runner/resources/app_icon.ico` from the
   logo (16–256 px sizes).
7. ⬜ **Code signing — deferred.** v0.1.0 ships unsigned; the README explains
   the SmartScreen "More info → Run anyway" step. Revisit signing later
   (e.g. SignPath's free plan for open-source projects).

**Done when:** a Windows CI build produces the installer and zip, and the
app launches from both on a clean Windows 10/11 machine.

## Phase 4 — Release automation ⬜

New workflow `.github/workflows/release.yml`, triggered by pushing a `v*` tag:

1. ⬜ **Check the version:** the tag (minus `v` and any `-rcN`) must equal the
   `version` in `pubspec.yaml`, otherwise fail.
2. ⬜ **Linux job** (`ubuntu-22.04`, the oldest supported runner, so the
   binary works on more distros): install
   `libgtk-3-dev libmpv-dev libsqlite3-dev ninja-build clang cmake pkg-config`;
   format, analyze, test; `flutter build linux --release`; package
   `anime-watcher-<ver>-linux-x64.tar.gz` containing `bundle/`, `install.sh`,
   `uninstall.sh`, the `.desktop` file, `LICENSE`, `NOTICE`, `README.md`.
3. ⬜ **Windows job** (`windows-latest`): test, build, run Inno Setup
   (`iscc`), produce `anime-watcher-<ver>-windows-x64-setup.exe` and
   `anime-watcher-<ver>-windows-x64-portable.zip`.
4. ⬜ **Publish job:** generate `SHA256SUMS.txt`; create a **draft** GitHub
   release with all files attached and the notes taken from `CHANGELOG.md`.
   Tags containing `-rc` are marked as pre-releases.
5. ⬜ **Pin Flutter** to `3.47.5` in both `ci.yml` and `release.yml`.

**Done when:** pushing `v0.1.0-rc1` produces a draft pre-release with all
four files.

## Phase 5 — Manual testing ⬜

Using the `-rc` builds, on a real machine with a fresh app-support folder.
Run the full list on **Linux** and on **Windows**.

**Install**
- [ ] Linux: `./install.sh` (per-user) — launcher appears in the app menu
      with the right icon; dependency step detects the package manager.
- [ ] Linux: `./install.sh --system` works; `./uninstall.sh` removes
      everything.
- [ ] Windows: installer runs (after the SmartScreen prompt), Start-menu entry
      and icon appear, uninstaller removes the app.
- [ ] Windows: portable zip runs straight after unzipping.

**MyAnimeList client ID**
- [ ] Fresh install, no ID: the first-run banner shows; adding a show without
      metadata works; no network errors.
- [ ] Paste a valid ID in Settings: matching works immediately, and the ID
      survives a restart.
- [ ] Paste an invalid ID: the "rejected" message appears.

**Library**
- [ ] Add a single show: correct MAL match, cover, genres; episodes grouped
      by season.
- [ ] Odd file names (`[Group] Show - 05 [1080p].mkv`, specials, several
      season folders).
- [ ] Bulk import: keep / change match / add without metadata / skip all work.
- [ ] Adding the same folder twice is rejected.

**Playback**
- [ ] Plays with audio: `.mkv` and `.mp4`, and a file with embedded subtitles.
- [ ] Quit mid-episode and reopen: resumes at the saved position.
- [ ] At the watched threshold the episode is marked watched and the next one
      plays.
- [ ] Shortcuts: space, J/I, arrows, F, N/P, Esc (leaves fullscreen first,
      then goes back to the library).
- [ ] "Continue watching" shelf and button pick the right episode.

**Offline and disk changes**
- [ ] Restart with the network off: covers load from the cache, everything
      else works.
- [ ] Add a new episode file and restart: the startup rescan picks it up.
- [ ] Unplug or rename a show's drive/folder and restart: it is skipped and
      its history kept.

**Settings and desktop integration**
- [ ] Watched threshold and clear history work and persist.
- [ ] Linux: Wayland and X11 — window icon, title "Anime Watcher", grouping
      with the launcher, acrylic effect or a clean fallback.
- [ ] Windows: acrylic effect, title bar, high-DPI scaling.

Each failure becomes a GitHub issue; fix blockers and tag the next `-rcN`.

## Phase 6 — Release ⬜

1. ⬜ Finish `CHANGELOG.md`, merge to `main`, tag `v0.1.0`.
2. ⬜ Check the draft release: four files present, checksums match, notes
   correct.
3. ⬜ Download the published files on a clean Linux and a clean Windows
   machine: install, launch, play one episode.
4. ⬜ Publish the release.

## After v0.1.0

- **v0.1.x:** bug fixes from early users; an error log file; GitHub issue
  templates.
- **Distribution:** Flatpak (Flathub accepts the `io.github.ijaj.*` ID) or
  AppImage to remove the system-library dependency; AUR package; winget
  manifest for Windows.
- **Code signing** for the Windows installer.
- **Features:** the remaining settings (default library folder, theme,
  subtitle/audio language), a proper icon set (SVG source + all sizes), and
  movies & TV series via TMDB (ROADMAP phase 7).

## Responsibilities and effort

| Phase | Who | Effort |
|---|---|---|
| 1 Cleanup and identity | Claude (one PR) | Same day |
| 2 MAL client ID handling | Claude (one PR) | Same day |
| 3 Windows build | Claude (CI); maintainer confirms on a real PC | 1–2 days, depending on what breaks |
| 4 Release automation | Claude (one PR) + one test tag | Same day |
| 5 Manual testing | Maintainer, on Linux and Windows | ~1 hour per platform, plus fixes |
| 6 Release | Maintainer (tag + publish) | 15 min |
