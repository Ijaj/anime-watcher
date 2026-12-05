# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project uses [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - Unreleased

First public release. Linux and Windows desktop.

### Added
- Add a show folder to the library: the title and season are parsed from the
  folder name, matched on MyAnimeList, and filled in with cover, genres,
  synopsis and score.
- Episodes are listed grouped by season (with specials), parsed from file names
  such as `S01E05`, `Show - 05`, `EP05` and `[05]`.
- Built-in player (media_kit / mpv) that resumes where you left off, marks an
  episode watched at 90 %, and auto-plays the next episode.
- "Continue" button that picks the next episode to watch.
- Home view with a "Continue watching" shelf across all shows.
- Rescan a folder to pick up new downloads; mark episodes watched or unwatched.
- Search and sort the library by title, recently watched or recently added.
- Bulk import: point at a folder of show folders, review the MyAnimeList matches,
  and add them all.
- New episodes are detected automatically at startup; unplugged drives are
  skipped so their watch history is kept.
- Covers are cached locally for offline use.
- Settings page: MyAnimeList client ID, watched threshold (50–100 %), and clear
  watch history.
- Player keyboard shortcuts: space, J / I, arrow keys, F, N / P for next and
  previous episode, and Esc to return to the library.
- Windows desktop build with an installer (per-user) and a portable zip.
- Linux release tarball with `install.sh` and `uninstall.sh`, which add a
  launcher and an app-menu entry.
- Licensed under the Apache License 2.0 (`LICENSE` and `NOTICE`).

### Changed
- Bring your own MyAnimeList client ID: no ID is built in any more. Create one at
  https://myanimelist.net/apiconfig and paste it into Settings. Without an ID the
  app still works, but covers and metadata lookup are off and the add and bulk
  import dialogs say so.
- Application ID is now `io.github.ijaj.AnimeWatcher` (it was
  `com.example.anime_watcher`), and the window title is "Anime Watcher". Library
  data from earlier development builds may not be found under the new ID.
- Removed unused dependencies (`play_video`, `json_theme`, `toastification`,
  `fullscreen_window`, `filesystem_picker`) and bumped `win32` and `archive` so
  the app builds on current Dart.
