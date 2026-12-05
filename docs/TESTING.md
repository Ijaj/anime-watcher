# Manual testing checklist (release candidates)

This is the checklist the maintainer runs on every release candidate
(`v0.1.0-rcN`) before the final `v0.1.0` tag. Automated tests
(`flutter analyze`, `flutter test`) do not cover playback, native file
pickers, window chrome, installers or real MyAnimeList requests, so this
list does.

Run the whole list on **Linux and Windows**, using the files from the
release candidate's GitHub pre-release page. Each platform gets its own
`release_check` issue (see [Reporting](#reporting)).

## Before you start

### Test setup

- **Fresh app-support folder.** Quit the app first. Then delete the folder
  that holds `anime_watcher.db` and `covers/`:
  - Linux: `~/.local/share/io.github.ijaj.AnimeWatcher/`. (If that folder
    is missing, an older `~/.local/share/anime_watcher/` is used instead, so
    delete that too.)
  - Windows: `%APPDATA%\Ijaj\Anime Watcher\`.
- **Test library.** Make a folder, for example `~/anime-test/`, with a few
  show folders. Use short video files of any format the player supports
  (MP4 or MKV). Example layout:

  ```
  anime-test/
    Cowboy Bebop/
      Season 1/
        Cowboy Bebop - 01.mkv
        Cowboy Bebop - 02.mkv
    [Group] Some Show S02E05 [1080p].mkv   (one folder per show)
    EP fansub/
      EP01.mp4
      EP02.mp4
    Empty show/                             (no video files)
  ```

- **MyAnimeList client ID.** Keep a valid ID ready for section 2. Never paste
  it into an issue, a screenshot or a log.
- **Version in file names.** `<ver>` below means the version in the file
  name on the release page (for example `0.1.0`).

### What "pass" means

An item passes only when every part of its **Pass when** column is seen
exactly as written. Any crash, hang, missing or wrong text, wrong number,
or leftover file counts as a fail. Write down items that could not be run
and why.

## Release files

| File | Platform | Used in |
|---|---|---|
| `anime-watcher-<ver>-linux-x64.tar.gz` | Linux | 1.1 to 1.4 |
| `anime-watcher-<ver>-windows-x64-setup.exe` | Windows | 1.5, 1.6 |
| `anime-watcher-<ver>-windows-x64-portable.zip` | Windows | 1.7 |
| `SHA256SUMS.txt` | Both | 1.8 |

## 1. Install and uninstall

| ID | Platform | Step | Pass when |
|---|---|---|---|
| 1.1 | Linux | Extract the tarball (`tar -xzf anime-watcher-<ver>-linux-x64.tar.gz`), then run `./anime-watcher-<ver>/install.sh`. Let it install missing libraries. | Installs under `~/.local` without asking for root. The app-menu entry "Anime Watcher" and its icon appear. Running `anime-watcher` in a terminal opens the app on the empty library. Any package manager step finishes without errors. |
| 1.2 | Linux | Run `install.sh --no-deps` on a clean user account. | Installs the same files and launcher. No package manager runs. |
| 1.3 | Linux | Run `sudo ./install.sh --system`. | Installs under `/opt`. The launcher and app-menu entry work for all users. |
| 1.4 | Linux | Run `uninstall.sh` for the install you made in 1.1 and in 1.3 (use the copy in the same folder as that install). | The binary, launcher and app-menu entry are gone. The app no longer starts from the menu or the terminal. Note in the issue whether the library data (`anime_watcher.db`, `covers/`) was kept or removed, and check the result matches what the script printed. |
| 1.5 | Windows | Run `anime-watcher-<ver>-windows-x64-setup.exe`. Tick the optional desktop shortcut or leave it unticked. | Installs to `%LOCALAPPDATA%\Programs\Anime Watcher` with no administrator prompt. The Start menu item "Anime Watcher" exists (always created), and the desktop shortcut exists only if it was ticked. The app starts from either shortcut. Expected: SmartScreen warns because builds are unsigned. Pass when "More info", then "Run anyway" lets the install continue. |
| 1.6 | Windows | Uninstall from Settings, Apps, Installed apps. | The program folder and any shortcuts are removed. Note in the issue whether app data was kept, and check it matches what the uninstaller said. |
| 1.7 | Windows | Extract the portable zip to a new folder (not `Program Files`). Run `anime_watcher.exe`. | The app starts with no install step, no shortcuts are created, and no "missing DLL" error appears. The folder contains `libmpv-2.dll` and `sqlite3.dll` next to the exe. |
| 1.8 | Both | Check the downloaded file against `SHA256SUMS.txt`. Linux: `sha256sum -c SHA256SUMS.txt --ignore-missing`. Windows: `certutil -hashfile <file> SHA256` and compare by hand. | Each downloaded file's hash matches its line. |

## 2. MyAnimeList client ID

Strings are quoted exactly as the app shows them (see the release plan,
section 3.2). Run 2.1 to 2.4 with no ID saved, on a fresh app-support folder.

| ID | Platform | Step | Pass when |
|---|---|---|---|
| 2.1 | Both | Start on an empty library with no ID. | The home banner reads `Add your MyAnimeList client ID in Settings to fetch covers and details.` with an "Open Settings" button. The button opens Settings. |
| 2.2 | Both | Open Settings. Read the helper text and instructions. Press the copy button next to the URL. Paste it somewhere. | The helper text reads `No client ID set — metadata lookup is off`. The instructions read `Create a client ID at https://myanimelist.net/apiconfig (App Type: other), then paste it here.` The URL is selectable text. The pasted text is exactly `https://myanimelist.net/apiconfig`. |
| 2.3 | Both | Click the + button (tooltip "Add To Library"), then type a title and search. | The dialog does not search. It shows `Add a MyAnimeList client ID in Settings to fetch covers and details.` with an "Open Settings" button. Choosing "Add Without Metadata" adds the show with the typed title. |
| 2.4 | Both | Start bulk import, pick a parent folder with two or more show folders. | The dialog shows the same no-ID message and "Open Settings" at the top. The action button reads `Add All Without Metadata`. It adds every chosen folder without metadata. No match review is shown. |
| 2.5 | Both | Paste a valid client ID in Settings and save. Go back to the home screen. Add a show. Close and reopen the app. | Settings shows `Using your client ID`. The home banner is gone. The add dialog searches and shows cover, genres and episode count. After the restart the ID is still saved and Settings still shows `Using your client ID`. |
| 2.6 | Both | Clear the ID in Settings. | Settings goes back to `No client ID set — metadata lookup is off`. On an empty library the home banner returns. |
| 2.7 | Both | Save `not-a-real-id` as the ID. Add a show. | The app shows `MyAnimeList rejected the client ID. Check it in Settings.` It does not crash. "Add Without Metadata" still works. Restore your valid ID afterwards. |

## 3. Adding shows

| ID | Platform | Step | Pass when |
|---|---|---|---|
| 3.1 | Both | Add a show folder with season sub-folders (for example `Cowboy Bebop`) with a valid ID. Review the preview, then choose "Add To Library". | The preview shows the parsed title, type, genres, episode count and seasons on disk. The show appears in the sidebar with its cover. Episodes are grouped by season. |
| 3.2 | Both | Check the episode numbers for files named `S01E05`, `Show - 05`, `EP05`, `[05]`. | Each file gets the episode number from its name. Nothing is shown twice or left unnumbered. |
| 3.3 | Both | Add the same folder a second time. | The second add is refused with a message. The library has one entry for that folder. |
| 3.4 | Both | Start bulk import on the test library, which contains one folder already in the library. Use the native folder picker to choose it. | The native folder picker opens and returns the chosen folder. The folder already in the library is not listed for import. Every other sub-folder is matched and listed for review. |
| 3.5 | Both | In the bulk review, use each action on a different show: keep the match, change the match, search again, add without metadata, skip. Then add. | Each action does what its label says. Only the chosen shows are added. Skipped shows are not added. |

## 4. Playback and progress

| ID | Platform | Step | Pass when |
|---|---|---|---|
| 4.1 | Both | Play an episode from the episode list. | Video and audio play with no errors on screen. Time and progress display update while playing. |
| 4.2 | Both | Play for about 30 seconds, quit, reopen, and play the same episode. | Playback starts at, or a few seconds before, the position where you quit. |
| 4.3 | Both | Seek to at least 90 % of an episode, then continue or let it run. | The episode is marked watched. Its indicator in the episode list changes. |
| 4.4 | Both | Let an episode end. Then press Back. | The next episode starts on its own. Back returns to the library. |
| 4.5 | Both | Mark an episode watched, then unwatched, from the episode list. | Each change shows at once and survives a restart. |
| 4.6 | Both | Press the Continue button on a show. Then open the home screen. | Continue starts the next unwatched episode. The "Continue watching" shelf lists recently watched shows. Clicking a card resumes that episode. The Open show button opens the show. |
| 4.7 | Both | During playback press: Space, J, I, Left, Right, Up, Down, F. | Space pauses and plays. J and I go back and forward 10 seconds. Left and Right go back and forward 2 seconds. Up and Down change volume. F toggles fullscreen. |
| 4.8 | Both | During playback press N, then P, then Shift+N, then Shift+P. Then try the keyboard media next and previous keys, if your keyboard has them. | Each key moves to the next or previous episode. |
| 4.9 | Both | Enter fullscreen (F), then press Esc. Press Esc again. | The first Esc leaves fullscreen and stays in the player. The second Esc goes back to the library. |

## 5. Offline use and changes on disk

| ID | Platform | Step | Pass when |
|---|---|---|---|
| 5.1 | Both | Let covers download (add a show with a valid ID). Turn the network off, restart the app. | Covers still show in the sidebar and the header. |
| 5.2 | Both | With the network off, browse the library, open episodes and play one. | Browsing and playback work. Only new MyAnimeList lookups fail. |
| 5.3 | Both | Copy a new episode file into a show folder. Open that show, open the More menu and choose Rescan folder. | The new episode appears in the list. Nothing else changes. |
| 5.4 | Both | Close the app, copy a new episode file into a show folder, then start the app. | The new episode appears. A single summary snackbar reports what changed. |
| 5.5 | Both | Close the app. Make a show's folder unavailable (for example a removable drive, or rename the folder). Start the app, then bring the folder back. | With the folder missing the app starts normally, and the show is not removed. Its watch history is still there when the folder returns. |
| 5.6 | Both | Empty one show folder of its video files. Start the app. | The show is skipped by the startup rescan. Its watch history is kept. |
| 5.7 | Both | Type part of a title in the sidebar filter. Change the sort to title, recently watched, recently added. Restart the app. | The filter matches titles. Each sort order works. The chosen sort is still selected after the restart. |
| 5.8 | Both | Remove a show from the library. | The show leaves the library. Its files on disk are untouched. |

## 6. Settings

| ID | Platform | Step | Pass when |
|---|---|---|---|
| 6.1 | Both | Change the watched threshold to 70 %. Play an episode to about 75 %. Restart the app and check the setting. | The episode is marked watched at 75 %. The threshold is still 70 % after the restart. |
| 6.2 | Both | Use "Clear Watch History", then confirm with "Clear History". | All progress and watched marks are cleared. Library items remain. |

The MyAnimeList client ID is covered in section 2.

## 7. Desktop integration

| ID | Platform | Step | Pass when |
|---|---|---|---|
| 7.1 | Linux (Wayland) | Launch from the app menu in a Wayland session. Check the window title, the taskbar or dock entry, and the app-menu icon. | The title is `Anime Watcher`. The window and its taskbar entry show the app icon and are grouped with the launcher. Video plays. |
| 7.2 | Linux (X11) | Repeat 7.1 in an X11 session. | Same results as 7.1. |
| 7.3 | Windows | Check the window title bar, the taskbar button, and the exe Properties, Details tab. | The title bar and taskbar say `Anime Watcher`. Properties shows CompanyName `Ijaj`, ProductName and FileDescription `Anime Watcher`, and copyright `Copyright 2026 Ijaj. Licensed under the Apache License 2.0.` |
| 7.4 | Windows | Set display scale to 150 %, then 200 %. Open the app, the player, the Settings page and an add dialog. | Text is sharp. No control is cut off or overlaps. The window size and position are restored after a restart. |
| 7.5 | Windows | Look at the window background and the window effect. | The window renders as designed (acrylic effect, if the Windows version supports it). If it does not, note the Windows version. The app does not crash. |

## Reporting

- Record each run as a `release_check` issue, one per platform per
  release candidate. Tick each item that passed. Leave failed or
  skipped items unticked and say why in the notes.
- Each failure gets its own `bug_report` issue. Include OS and version,
  install method, the steps, the expected and actual result, and logs.
  Get logs by starting the app from a terminal (`anime-watcher` on
  Linux, `anime_watcher.exe` from Command Prompt on Windows) and copying
  the output from when the problem happened.
- Link each bug report in the `release_check` issue.
- Never include your MyAnimeList client ID in an issue.
