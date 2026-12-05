# Release plan — Anime Watcher v0.1.0 (parallel agent swarm)

Target: the first public release, published as a GitHub release with
downloadable builds for **Linux** (tarball + `install.sh`) and **Windows**
(installer + portable zip).

The code work is split across **18 sub-agents that all start at the same
time and never wait for each other**. This works because of three rules:

1. **Every file has exactly one owner.** No two agents edit the same file,
   so their branches merge in any order without conflicts.
2. **Everything agents share is fixed in advance** (section 3: code
   interfaces, UI strings, file paths, names). An agent builds against
   the contract, not against another agent's output.
3. **The orchestrator prepares the shared ground before spawning** (Step 0)
   and **merges each branch as soon as it arrives** (section 5). Agents
   that can only run after others (the integration verifier) are *spawned
   later*, not started early and left waiting.

Status legend: ✅ done · 🚧 in progress · ⬜ not started

---

## 1. Decisions

| # | Decision | Choice |
|---|---|---|
| D1 | License | **Apache-2.0**, copyright holder "Ijaj" |
| D2 | First version | **0.1.0** (`pubspec.yaml` → `0.1.0+1`) |
| D3 | Application ID | **`io.github.ijaj.AnimeWatcher`** (replaces `com.example.anime_watcher`) |
| D4 | MyAnimeList client ID | **No built-in ID.** Users paste their own into Settings; stored locally in the `settings` table of `anime_watcher.db`. The app stays usable without one. |
| D5 | Platforms in v0.1.0 | **Linux and Windows** |
| D6 | Execution | Parallel sub-agent swarm, cheapest model that can do each task (Haiku for mechanical work, Sonnet for logic and CI). No Opus sub-agents. |

---

## 2. Step 0 — Orchestrator prep (before any agent is spawned) ✅

Done once by the orchestrator (the main session), in one commit on the
integration branch `ccr-54808fbe-o2di87`. Every agent branches from this
commit. It is small (well under an hour) and is what lets the agents run
without waiting for each other.

### 2.1 Toolchain shared by all agents
- ✅ Install Flutter **3.47.5** at `/opt/flutter` and `apt-get install -y
  libsqlite3-dev` so every agent can run `flutter analyze` / `flutter test`
  locally.
- ✅ Run `flutter pub get` once to fill the shared pub cache. Agents then use
  `flutter pub get --offline`, so parallel runs don't race on downloads.
- ✅ If Flutter cannot be downloaded in the container, agents fall back to
  `dart format` plus code review only, and the orchestrator's merge gate
  (section 5) relies on CI instead.

### 2.2 Contract code (so dependent work compiles from day one)
- ✅ `lib/config.dart`: `MAL_CLIENT_ID` default value becomes `''`.
- ✅ `lib/services/mal_client.dart`: add
  - `class MalNoClientIdException extends MalException` with the message
    **S4** (section 3.2);
  - `bool get hasClientId => clientId.trim().isNotEmpty;`
  - `_get` throws `MalNoClientIdException` **before** any network request
    when `!hasClientId`.
- ✅ `lib/pages/settings_page.dart`: add
  `static Future<void> open(BuildContext context, LibraryRepository repository, MalClient malClient)`
  (pushes the page). `home.dart`'s `_openSettings` may keep its own code.
- ✅ `test/fakes.dart`: `FakeMalClient` passes `clientId: 'test-client-id'`
  to `super`, so existing tests keep "having" an ID.

### 2.3 Split shared test files (so each agent owns its own tests)
- ✅ Move the helpers at the top of `test/widget_test.dart` (lines 1–60:
  `pumpApp` etc.) to `test/test_helpers.dart`.
- ✅ Split the rest of `test/widget_test.dart` into:
  - `test/home_test.dart` — empty state, continue shelf, sidebar search,
    startup rescan;
  - `test/add_item_dialog_test.dart` — add dialog layout;
  - `test/bulk_import_dialog_test.dart` — bulk import review;
  - `test/settings_page_test.dart` — settings save / clear.
  Delete `test/widget_test.dart`.
- ✅ `flutter test` passes; commit; note the commit hash as **BASE** in the
  agent prompts.

### 2.4 Permissions needed from the maintainer
- ✅ Permission for agent **A14** to push a second branch,
  `ccr-54808fbe-o2di87-windows`, because Windows can only be built on a
  GitHub Windows runner, not in the Linux container. No other agent pushes;
  all others commit locally in their worktree.

---

## 3. Shared contract

Agents rely on these and must not change them. If an agent believes the
contract is wrong, it notes that in its final report and implements the
contract anyway; the orchestrator decides afterwards.

### 3.1 Code interfaces (all exist after Step 0)
| Symbol | Meaning |
|---|---|
| `AppConfig.malClientId` | `''` unless `--dart-define=MAL_CLIENT_ID=…` |
| `LibraryRepository.malClientId()` | `Future<String>`: the saved ID, else `AppConfig.malClientId` (so `''` when unset) |
| `LibraryRepository.malClientIdOverride()` / `setMalClientId(String?)` | Unchanged |
| `MalClient.hasClientId` | `true` when a non-blank ID is set |
| `MalClient.clientId` (getter/setter) | Unchanged; Settings updates it live |
| `MalNoClientIdException` | Thrown by `search` / `details` when no ID; subclass of `MalException` |
| `MalException` for 401/403 | Already exists, message **S7** |
| `SettingsPage.open(context, repository, malClient)` | Opens Settings from anywhere |
| `MalClient()` with no ID in tests | Safe: throws `MalNoClientIdException`, never touches the network |
| No new packages | Nobody edits `pubspec.yaml` except A01. If an agent needs a package, it says so in its report (see A14). |

### 3.2 UI strings (exact text, so tests written by different agents agree)
| ID | Where | Text |
|---|---|---|
| S1 | Settings, helper text when no ID saved | `No client ID set — metadata lookup is off` |
| S2 | Settings, helper text when an ID is saved | `Using your client ID` |
| S3 | Settings, instructions under the field | `Create a client ID at https://myanimelist.net/apiconfig (App Type: other), then paste it here.` |
| S4 | `MalNoClientIdException.message`; add / bulk dialogs | `Add a MyAnimeList client ID in Settings to fetch covers and details.` |
| S5 | Button next to S4 and S6 | `Open Settings` |
| S6 | Home banner (empty library and no ID) | `Add your MyAnimeList client ID in Settings to fetch covers and details.` |
| S7 | Rejected ID (exists already) | `MyAnimeList rejected the client ID. Check it in Settings.` |
| S8 | Add dialog, no-metadata action (existing button) | `Add Without Metadata` |
| S9 | Bulk dialog, no-ID action | `Add All Without Metadata` |

S3 shows the URL as selectable text with a copy button (no `url_launcher`;
rule: no new packages).

### 3.3 Names, paths and formats
| Thing | Value |
|---|---|
| Application ID | `io.github.ijaj.AnimeWatcher` |
| Display name / window title | `Anime Watcher` |
| Binary name (unchanged) | `anime_watcher` (Linux), `anime_watcher.exe` (Windows) |
| Linux launcher command | `anime-watcher` |
| Linux desktop file | `packaging/linux/io.github.ijaj.AnimeWatcher.desktop`, `Icon=io.github.ijaj.AnimeWatcher`, `StartupWMClass=io.github.ijaj.AnimeWatcher` |
| Linux icon source in a bundle | `bundle/data/flutter_assets/assets/logo.png` |
| Windows release folder | `build/windows/x64/runner/Release/` |
| Windows icon | `windows/runner/resources/app_icon.ico` (16, 24, 32, 48, 64, 128, 256 px) |
| Inno Setup script | `packaging/windows/anime-watcher.iss`; defines `AppVersion`, `SourceDir`, `OutputDir` passed with `/D`; output `anime-watcher-<ver>-windows-x64-setup.exe`; per-user install to `{localappdata}\Programs\Anime Watcher`; AppId GUID `{{8E3B6B52-4C1D-4A57-9C55-2F6B1E0A7A31}` |
| Release file names | `anime-watcher-<ver>-linux-x64.tar.gz`, `anime-watcher-<ver>-windows-x64-setup.exe`, `anime-watcher-<ver>-windows-x64-portable.zip`, `SHA256SUMS.txt`, all in `dist/` |
| `scripts/check_version.sh <tag>` | Exit 0 if the tag minus `v` and any `-rcN` equals the version in `pubspec.yaml` (before `+`); else print the mismatch and exit 1 |
| `scripts/changelog_notes.sh <version>` | Print the body of that version's `CHANGELOG.md` section; exit 1 if missing |
| `scripts/package_linux.sh <version>` | After `flutter build linux --release`: create `dist/anime-watcher-<ver>-linux-x64.tar.gz` with top folder `anime-watcher-<ver>/` holding `bundle/`, `install.sh`, `uninstall.sh`, the desktop file, `LICENSE`, `NOTICE`, `README.md` |
| CHANGELOG format | Keep a Changelog: `## [0.1.0] - YYYY-MM-DD` |
| Copyright line | `Copyright 2026 Ijaj` |
| Windows version info | CompanyName `Ijaj`, ProductName / FileDescription `Anime Watcher`, LegalCopyright `Copyright 2026 Ijaj. Licensed under the Apache License 2.0.` |
| Flutter version in CI | `3.47.5` |
| Dart formatting | `dart format -l 120` |

---

## 4. Agents

All 18 are spawned **at the same time**, right after Step 0, each with
`isolation: worktree` (its own git worktree and branch `swarm/<id>`), the
model shown, and a prompt containing: this file, its card below, and BASE.

### Rules that apply to every agent
- Edit **only** the files your card lists under *Owns*. Reading anything is
  fine. Shared read-only files: `test/test_helpers.dart`, `test/fakes.dart`,
  `docs/RELEASE.md`. Need a new test helper? Put it in a new file named
  after your agent (`test/fakes_a11.dart`).
- Build against section 3, never against another agent's branch.
- Before finishing: `dart format -l 120` on your Dart files, `flutter analyze`
  and `flutter test` pass (or say why you couldn't run them).
- Commit on your branch with a clear message; don't push (except A14).
- Final report: files changed, checks run and their result, anything the
  orchestrator must do (e.g. a package to add), any doubts about the contract.

### Summary

| ID | Agent | Model | Owns |
|---|---|---|---|
| A01 | Assets & pubspec | Haiku | `assets/*` (deletions), `pubspec.yaml`, `pubspec.lock` |
| A02 | Linux identity | Haiku | `linux/CMakeLists.txt`, `linux/my_application.cc` |
| A03 | Linux packaging | Haiku | `packaging/linux/**` |
| A04 | Windows identity | Haiku | `windows/runner/main.cpp`, `windows/runner/Runner.rc` |
| A05 | Windows icon | Haiku | `windows/runner/resources/app_icon.ico` |
| A06 | License | Haiku | `LICENSE`, `NOTICE` |
| A07 | README | Haiku | `README.md` |
| A08 | Roadmap & changelog | Haiku | `ROADMAP.md`, `CHANGELOG.md` |
| A09 | MAL core tests | Haiku | `test/mal_client_test.dart` (new), `test/library_repository_test.dart` |
| A10 | Settings page | Sonnet | `lib/pages/settings_page.dart`, `test/settings_page_test.dart` |
| A11 | Add dialog | Sonnet | `lib/components/add_item_dialog.dart`, `test/add_item_dialog_test.dart` |
| A12 | Bulk import | Sonnet | `lib/components/bulk_import_dialog.dart`, `lib/services/bulk_importer.dart`, `test/bulk_import_dialog_test.dart`, `test/bulk_importer_test.dart` |
| A13 | Home banner | Haiku | `lib/pages/home.dart`, `test/home_test.dart` |
| A14 | Windows build | Sonnet | `.github/workflows/windows.yml` (new), `windows/CMakeLists.txt`, `windows/flutter/**`, `lib/main.dart` |
| A15 | Windows installer | Haiku | `packaging/windows/**` |
| A16 | Release scripts | Haiku | `scripts/**` |
| A17 | Release workflow | Sonnet | `.github/workflows/release.yml` (new), `.github/workflows/ci.yml` |
| A18 | Testing docs | Haiku | `docs/TESTING.md`, `.github/ISSUE_TEMPLATE/**` |

11 Haiku, 7 Sonnet. No file appears twice.

**Progress:** all 18 agents plus V1 and V2 merged into `ccr-54808fbe-o2di87`; every branch passed the merge gate first time (no ownership violations, no conflicts). Windows CI is green (exe, `libmpv-2.dll`, `sqlite3.dll` in the build). Follow-ups by the orchestrator: restored the Linux legacy data-folder note V2 removed by mistake; added the `native_assets` install rule to `linux/CMakeLists.txt` (A14 found Windows was missing `sqlite3.dll` for the same reason) and library checks to both release jobs. Not verifiable in the container: the Linux release build (a GitHub download it needs is blocked here) — the rc1 run is its first real test.

### Agent cards

**A01 — Assets & pubspec (Haiku)**
- Delete `assets/testvideo.mp4`, `assets/testvideo_encrypt.mp4`,
  `assets/eleisure.cer`, `assets/example_subtitles.srt`,
  `assets/purple_dark.json` (confirm with grep that nothing references them).
- `pubspec.yaml`: assets list only `assets/logo.png`; `version: 0.1.0+1`;
  description `Track and play the anime you already have on disk`; remove
  the commented-out font boilerplate.
- Done when: `flutter pub get --offline`, analyze and test pass.

**A02 — Linux identity (Haiku)**
- `linux/CMakeLists.txt`: `APPLICATION_ID` → `io.github.ijaj.AnimeWatcher`.
- `linux/my_application.cc`: both window titles (header bar and plain) →
  `Anime Watcher`.
- Report where the app-support directory (database) ends up with the new ID
  (from `path_provider`'s Linux implementation), for the README.
- Done when: `flutter build linux --release` succeeds, if the toolchain allows.

**A03 — Linux packaging (Haiku)**
- Rename the desktop file to `io.github.ijaj.AnimeWatcher.desktop` with the
  values in 3.3.
- `install.sh`: install the desktop file and icon under the application ID;
  take the icon from `$BUNDLE_DIR/data/flutter_assets/assets/logo.png`; drop
  the no-op `sed`; also find the bundle in the tarball layout from 3.3
  (`bundle/` next to the script).
- `uninstall.sh`: remove the new names, and also the old
  `anime-watcher.desktop` / `anime-watcher.png` if present.
- Done when: `shellcheck` is clean and a dry run against a fake `bundle/`
  folder (with a dummy binary and logo) installs and uninstalls cleanly
  under a temporary `HOME`.

**A04 — Windows identity (Haiku)**
- `windows/runner/main.cpp`: window title → `L"Anime Watcher"`.
- `windows/runner/Runner.rc`: version-info values from 3.3; keep
  InternalName / OriginalFilename as `anime_watcher` / `anime_watcher.exe`.
- Done when: the diff touches only those values.

**A05 — Windows icon (Haiku)**
- Regenerate `app_icon.ico` from `assets/logo.png` at the sizes in 3.3 (e.g.
  Python + Pillow in your scratch directory). The logo is 192 px, so the
  256 px entry is upscaled; say so in the report.
- Done when: the file's header lists all seven sizes.

**A06 — License (Haiku)**
- `LICENSE`: the full, unmodified Apache-2.0 text.
- `NOTICE`: `Anime Watcher` / `Copyright 2026 Ijaj`, plus a short line
  noting that release builds include mpv (via media_kit) and other
  third-party components under their own licenses.

**A07 — README (Haiku)**
Write against the contract; the features land in parallel.
- Remove "A built-in MyAnimeList client ID is included…"; add a
  "MyAnimeList client ID" section: why it's needed, how to create one (S3),
  where to paste it, that it is stored locally, and that the app works
  without one (no covers or details).
- Install sections: Linux tarball (`install.sh`, from the release page) and
  Windows (installer or portable zip; SmartScreen "More info → Run anyway"
  because builds are unsigned).
- "Known limitations": anime only; unsigned Windows builds; needs your own
  MAL client ID.
- License section (Apache-2.0). Update the Status section for v0.1.0.

**A08 — Roadmap & changelog (Haiku)**
- `ROADMAP.md`: remove the settled "toolchain floor" item; in Phase 8, link
  to `docs/RELEASE.md` instead of repeating it.
- `CHANGELOG.md` in the format from 3.3, with `## [0.1.0] - Unreleased`
  (the date is set at tag time) summarising the features in the README and
  the changes in this plan.
- Done when: `scripts/changelog_notes.sh`'s contract would find the section
  (a `## [0.1.0]` heading followed by a body).

**A09 — MAL core tests (Haiku)**
- `test/mal_client_test.dart`: no ID → `hasClientId` false, `search` and
  `details` throw `MalNoClientIdException` without a request (inject a `Dio`
  whose adapter fails the test if called); setting `clientId` flips
  `hasClientId`; a 401 and a 403 response map to S7 (fake `HttpClientAdapter`).
- `test/library_repository_test.dart`: update the client-ID test — unset →
  `''`, save / trim / clear round-trip.

**A10 — Settings page (Sonnet)**
- Helper text S1 / S2; instructions S3 with the URL as `SelectableText` and a
  copy-to-clipboard icon button; keep Save / Clear; keep the `open` helper
  from Step 0 unchanged.
- On save or clear, update `malClient.clientId` immediately (already done;
  keep it).
- Tests: no ID shows S1 and S3; saving shows S2 and sets `mal.clientId`;
  clearing goes back to S1; the copy button puts the URL on the clipboard.

**A11 — Add dialog (Sonnet)**
- If `!malClient.hasClientId`: don't search; show S4 with an S5 button
  (`SettingsPage.open`); offer S8, which adds the item with the typed title
  (the existing no-match fallback path).
- After returning from Settings, re-check `hasClientId` so a newly pasted ID
  works without reopening the dialog.
- Catch `MalNoClientIdException` like other `MalException`s.
- Tests (use the real `MalClient()` for "no ID"): S4, S5 and S8 shown; S8
  adds the item; the existing layout test still passes.

**A12 — Bulk import (Sonnet)**
- `BulkImporter`: with no ID, skip matching entirely; every candidate starts
  as "no metadata" (no requests).
- `BulkImportDialog`: with no ID, show S4 + S5 at the top, replace the add
  button with S9 (adds every chosen folder without metadata), and hide "search
  again / change match". Re-check `hasClientId` after returning from Settings
  and offer to match then.
- Tests: importer with no ID makes zero search calls; dialog with no ID shows
  S4 / S9 and adds the folders; the existing review test still passes (it
  uses `FakeMalClient`, which has an ID).

**A13 — Home banner (Haiku)**
- When the library is empty and `!malClient.hasClientId`, show S6 with an S5
  button above the empty state. Hide it once an ID is saved (re-check after
  returning from Settings) or once the library has items.
- Tests in `test/home_test.dart`: banner shown with `MalClient()` and an
  empty library; hidden with `FakeMalClient`; existing home tests pass.

**A14 — Windows build (Sonnet)**
- New `.github/workflows/windows.yml` on `windows-latest`, triggered by
  pushes to `ccr-54808fbe-o2di87-windows`, pull requests and `main`: Flutter
  3.47.5, `pub get`, `flutter test`, `flutter build windows --release`, then
  check that `anime_watcher.exe`, `libmpv-2.dll` and `sqlite3.dll` are in the
  release folder; upload the folder as a workflow artifact.
- Push to `ccr-54808fbe-o2di87-windows` (after the maintainer approves it,
  Step 0.4) and iterate until green, reading logs with `gh api`.
- Likely fixes, inside the files you own: `sqflite_common_ffi`
  initialisation on Windows in `lib/main.dart`; copying `sqlite3.dll` next to
  the exe via an install rule in `windows/CMakeLists.txt`.
- If a fix really needs a package (e.g. `sqlite3_flutter_libs`), add it
  **only on your pushed branch** to prove it works, and list it in your
  report; the orchestrator applies it to `pubspec.yaml` at merge time (A01
  owns that file in the swarm).
- Done when: the Windows workflow is green and the artifact contains the
  three files.

**A15 — Windows installer (Haiku)**
- `packaging/windows/anime-watcher.iss` per 3.3: copies everything in
  `SourceDir`, Start-menu shortcut "Anime Watcher", optional desktop
  shortcut, uninstaller, `SetupIconFile` = the app icon path, `LicenseFile` =
  `LICENSE`, `PrivilegesRequired=lowest`, x64 only.
- `packaging/windows/README.md`: how to build the installer locally with
  `iscc`.
- Done when: the script compiles with Inno Setup 6 (e.g. under `wine` if
  available; otherwise review it carefully and say it was not compiled).

**A16 — Release scripts (Haiku)**
- Write the three scripts in 3.3 (bash, `set -euo pipefail`).
- Self-test each in a temporary directory: matching and mismatching tags,
  `-rc1` suffix, a sample CHANGELOG with two versions, a fake `bundle/` for
  packaging.
- Done when: `shellcheck` is clean and the self-tests pass.

**A17 — Release workflow (Sonnet)**
- `.github/workflows/release.yml`, triggered by tags `v*`:
  1. `check` job: `scripts/check_version.sh "$GITHUB_REF_NAME"`.
  2. `linux` job (`ubuntu-22.04`): install `libgtk-3-dev libmpv-dev
     libsqlite3-dev ninja-build clang cmake pkg-config`, format / analyze /
     test, `flutter build linux --release`, `scripts/package_linux.sh`,
     upload `dist/`.
  3. `windows` job (`windows-latest`): test, `flutter build windows
     --release`, install Inno Setup (`choco install innosetup`), run `iscc`
     with the `/D` values from 3.3, zip the release folder as the portable
     zip, upload `dist/`.
  4. `publish` job (needs all): `SHA256SUMS.txt`; draft GitHub release named
     after the tag, notes from `scripts/changelog_notes.sh`, all files
     attached; tags containing `-rc` are marked pre-release.
- `.github/workflows/ci.yml`: pin Flutter `3.47.5`; nothing else.
- The scripts and the `.iss` file are written in parallel by A15 / A16; call
  them exactly as 3.3 specifies.
- Done when: `actionlint` (if available) is clean; the real test is the
  `v0.1.0-rc1` tag in section 6.

**A18 — Testing docs (Haiku)**
- `docs/TESTING.md`: the manual checklist from section 7, for Linux and
  Windows, with what "pass" means for each item.
- `.github/ISSUE_TEMPLATE/bug_report.yml` (OS, version, steps, logs) and
  `release_check.yml` (the checklist as checkboxes, one issue per platform
  per release candidate).

---

## 5. Orchestrator: merge as results arrive ✅

No agent waits for this; it runs while the others are still working.

1. When an agent reports done, check its diff touches only the files it
   owns. If not, send it back (`SendMessage`) to undo the extra edits.
2. Merge gate: merge its branch into a throw-away copy of the current
   integration branch, run format / analyze / test there.
   - Pass → merge into `ccr-54808fbe-o2di87` and push.
   - Fail → send the failure to that agent (`SendMessage`, its context is
     kept); it fixes on its own branch. Other merges continue meanwhile.
3. Because files are disjoint, merge order doesn't matter. A failure that
   only appears after combining two branches goes to the integration verifier
   (below) rather than blocking either agent.
4. When A14 reports a needed package, apply it to `pubspec.yaml` /
   `pubspec.lock` at merge time.

### Agents spawned later (spawned when their input exists, so never idle)
| ID | Spawned when | Model | Task |
|---|---|---|---|
| V1 | All branches except A14 merged (started early so it doesn't wait for the Windows CI loop; it must not touch A14's files) | Sonnet | Full format / analyze / test / `flutter build linux --release` on the integration branch; fix cross-agent breakage; check every S1–S9 string appears where section 3.2 says; check every path in 3.3 exists. May edit any file (nobody else is running). |
| V2 | V1 done | Haiku | Read README, CHANGELOG, TESTING and this file against the merged code; fix wording that no longer matches. |

---

## 6. Release candidate (orchestrator + maintainer) ⬜

1. ⬜ Set the CHANGELOG date, push `v0.1.0-rc1` (maintainer approves tag
   pushes).
2. ⬜ The release workflow produces a draft pre-release with four files. If a
   job fails, spawn a Sonnet fixer that owns only the failing workflow or
   script, then tag `-rc2`.

## 7. Manual testing (maintainer) ⬜

Full checklist in `docs/TESTING.md` (A18). Run it on Linux **and** Windows
using the `-rc` downloads, with a fresh app-support folder. It covers:
installing and uninstalling (tarball, `--system`, Windows installer,
portable zip); first run with no MAL client ID, a valid ID, a rejected ID;
adding shows singly and in bulk; playback, resume, auto-advance and
shortcuts; offline use and disk changes; settings; desktop integration
(Wayland / X11, Windows title bar and high-DPI).

Each failure becomes an issue; fixes go to small Haiku/Sonnet agents that
own only the affected files, then the next `-rcN`.

## 8. Release (maintainer) ⬜

1. ⬜ Tag `v0.1.0` on `main` after merging the integration branch.
2. ⬜ Check the draft: four files, checksums match, notes correct.
3. ⬜ Install from the published files on clean Linux and Windows machines,
   play one episode.
4. ⬜ Publish.

## 9. Timeline

```
Step 0 (orchestrator) ──► A01 … A18 all start together ──► V1 ──► V2 ──► rc1 ──► manual test ──► v0.1.0
                           │  each merged as it finishes  │
                           └──────── no agent waits ───────┘
```

| Stage | Who | Effort |
|---|---|---|
| Step 0 | Orchestrator | < 1 hour |
| A01–A18 | 18 agents in parallel | Most minutes; A14 (Windows CI) longest, hours depending on what breaks |
| V1, V2 | 2 agents, one after the other | < 1 hour |
| rc1 | Orchestrator + maintainer | 30 min CI |
| Manual testing | Maintainer | ~1 hour per platform, plus fixes |
| Release | Maintainer | 15 min |

## After v0.1.0

- **v0.1.x:** bug fixes; an error log file.
- **Distribution:** Flatpak (Flathub accepts `io.github.ijaj.*`) or AppImage;
  AUR package; winget manifest.
- **Code signing** for Windows.
- **Features:** remaining settings (default library folder, theme,
  subtitle/audio language), a proper icon set, movies & TV series via TMDB
  (ROADMAP phase 7).
