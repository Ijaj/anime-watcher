# Anime Watcher

A Flutter desktop app that indexes the anime you already have on disk,
matches it against MyAnimeList, plays it in a built-in player, and
remembers exactly where you stopped. Everything except the initial
metadata lookup works offline.

Point it at a show's folder → it parses the title/season, matches it on
MyAnimeList (cover, genres, synopsis, score), lists every episode on disk,
and plays them with resume support.

### Status

Version 0.1.0 is the first public release. Linux and Windows desktop are
the supported targets (no mobile or web build). See the
[releases page](https://github.com/Ijaj/anime-watcher/releases) for
downloads, [CHANGELOG.md](CHANGELOG.md) for what changed, and
[ROADMAP.md](ROADMAP.md) for what is still open (movies and TV series,
a few settings, packaging polish).

### Features
- Add a show folder → title/season parsed from the folder name → matched on
  MyAnimeList (cover, genres, synopsis, score).
- Episodes grouped by season (with specials), parsed from file names like
  `S01E05`, `Show - 05`, `EP05`, `[05]`.
- Built-in player (media_kit / mpv): resumes where you left off, marks an
  episode watched at 90 %, auto-plays the next one.
- "Continue" button picks the next episode to watch.
- Rescan a folder to pick up new downloads; mark episodes watched/unwatched.
- Home view with a "Continue watching" shelf across all shows.
- Search and sort the library (title, recently watched, recently added).
- Bulk import: point at a folder of show folders, review the MAL matches,
  add them all (or add them without metadata).
- New episodes are picked up automatically at startup (unplugged drives are
  skipped).
- Covers are cached locally for offline use.
- Settings: MyAnimeList client ID, watched threshold, clear watch history.
- Player shortcuts: space, J / I, arrows, F, plus N / P for next/previous
  episode and Esc to go back.

## MyAnimeList client ID

Cover, genre, synopsis and score lookups use the MyAnimeList API, which
needs a client ID. Release builds do not include one. Without it the app
still works: you can add shows and play them, but without covers or
details.

To get one:

1. Sign in to MyAnimeList and create a client ID at
   https://myanimelist.net/apiconfig (App Type: other).
2. Open **Settings** in Anime Watcher, paste the ID and save.

The ID is stored locally in the app's database (`anime_watcher.db`) and is
only sent to the MyAnimeList API (`api.myanimelist.net`); cover images are
downloaded without it. Settings shows whether an ID is saved, and
changes take effect immediately. If MyAnimeList rejects the ID, the app
says so and asks you to check it in Settings.

## Installing a release

Downloads are on the
[releases page](https://github.com/Ijaj/anime-watcher/releases). Each
release has these files (`<version>` is for example `0.1.0`):

| File | Platform |
|---|---|
| `anime-watcher-<version>-linux-x64.tar.gz` | Linux (x64) |
| `anime-watcher-<version>-windows-x64-setup.exe` | Windows installer |
| `anime-watcher-<version>-windows-x64-portable.zip` | Windows, no install |
| `SHA256SUMS.txt` | Checksums for the files above |

### Linux

```sh
tar -xzf anime-watcher-<version>-linux-x64.tar.gz
cd anime-watcher-<version>
./install.sh            # installs to ~/.local and adds an app-menu entry
./install.sh --system   # installs to /opt instead (needs sudo)
./uninstall.sh          # removes it again
```

`install.sh` also installs mpv, sqlite3 and gtk3 with your package manager
(pacman, apt, dnf or zypper) if they are missing. Pass `--no-deps` to skip
that step.

### Windows

- **Installer:** run `anime-watcher-<version>-windows-x64-setup.exe`. It
  installs for the current user only (no administrator rights) to
  `%LOCALAPPDATA%\Programs\Anime Watcher`, with a Start menu shortcut and an
  optional desktop shortcut. Remove it from Apps & features.
- **Portable:** extract the zip anywhere and run `anime_watcher.exe`.

The Windows builds are not code-signed yet, so SmartScreen may warn you.
Click **More info**, then **Run anyway**.

Check a download against `SHA256SUMS.txt` if you want to verify it.

## Running from source

Requires the Flutter SDK (stable channel, 3.47.5 is what CI uses) with
desktop support enabled for your platform
(`flutter config --enable-linux-desktop` or `--enable-windows-desktop`).

**Linux runtime/build libraries** — the built-in player links against mpv,
and the database uses sqlite3 at runtime:

```sh
# Arch
sudo pacman -S --needed mpv sqlite gtk3 base-devel cmake ninja clang pkgconf

# Debian / Ubuntu
sudo apt install libmpv-dev libsqlite3-dev libgtk-3-dev cmake ninja-build clang pkg-config
```

Then:

```sh
git clone https://github.com/Ijaj/anime-watcher.git
cd anime-watcher
flutter pub get
flutter run -d linux   # or -d windows
```

To build with a client ID baked in for your own use, add
`--dart-define=MAL_CLIENT_ID=<id>`. Otherwise paste it into Settings (see
[MyAnimeList client ID](#myanimelist-client-id)).

## Where your data lives

The library database and cached covers (`anime_watcher.db`, `covers/`) live in
the app-support directory:

- **Linux:** `~/.local/share/io.github.ijaj.AnimeWatcher/` (or
  `$XDG_DATA_HOME/io.github.ijaj.AnimeWatcher/`). If that folder doesn't
  exist yet but an older `~/.local/share/anime_watcher/` does, the app keeps
  using the older one. Data under the old development ID
  (`com.example.anime_watcher`) is not picked up.
- **Windows:** `%APPDATA%\Ijaj\Anime Watcher\` (Roaming), named after the
  company and product name in the exe.

Uninstalling does not delete this folder. Delete it yourself to start fresh.

## Building release files

Linux:

```sh
flutter build linux --release
scripts/package_linux.sh 0.1.0   # writes dist/anime-watcher-0.1.0-linux-x64.tar.gz
```

The build is in `build/linux/x64/release/bundle/`. It needs the system
libraries listed above from the host; they are standard desktop-Linux
libraries.

Windows (on Windows, with Visual Studio's C++ desktop workload):

```sh
flutter build windows --release   # output in build/windows/x64/runner/Release/
```

To make the installer, see [packaging/windows/README.md](packaging/windows/README.md)
(uses Inno Setup's `iscc`).

## Known limitations

- Metadata lookup is anime only. Movies and TV series can be added by typed
  title, without MyAnimeList details; TMDB support is planned.
- Linux and Windows desktop only.
- Windows builds are unsigned, so SmartScreen warns on first run.
- Covers and details need your own MyAnimeList client ID.

## License

Anime Watcher is licensed under the Apache License 2.0. See
[LICENSE](LICENSE) and [NOTICE](NOTICE). Copyright 2026 Ijaj. Release builds
include mpv (via media_kit) and other third-party components under their own
licenses.

## Tests

```sh
flutter analyze
flutter test
```
