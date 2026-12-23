<h1 align="center">🩸 Pulse</h1>

<p align="center">
  <strong>Everyone needs a <a href="https://blood-lang.org/">blood</a>y Pomodoro app.</strong><br>
  <em>Pun intended.</em>
</p>

<p align="center">
  <img src="docs/pulse.png" width="360" alt="Pulse running a focus session with 18 minutes and 22 seconds left, a partially drained blood-red dial, and two sessions complete">
</p>

<p align="center">
  <a href="https://github.com/successkrisz/blood-pulse/releases/latest">Download for Apple silicon</a> ·
  <a href="#cli">Use the CLI</a> ·
  <a href="#build-and-test">Build from source</a>
</p>

Start a 25-minute focus session in Terminal, watch the blood drain from the dial, and take a break when the bell rings. The Mac window, menu bar, and CLI all share one timer.

## Menu bar

While Pulse is running, a drop and the time remaining appear in the macOS menu bar. Click the countdown to see the current phase and start, pause, resume, reset, or skip it. The timer controls are disabled while you edit session lengths.

Closing the window with the red button or ⌘W keeps the timer and alerts running. Choose **Show Pulse** from the countdown menu or click the Dock icon to reopen the window. Choose **Quit Pulse** to exit the app and remove the menu bar item. Quit leaves an active deadline saved.

## CLI

From a source build, run these commands in the project directory. If you downloaded the standalone binary, use its path in place of `./build/pulse`.

```sh
./build/pulse start
./build/pulse watch
```

Ctrl-C stops watching and leaves the countdown running. Use another terminal or the window to control it. Space starts, pauses or resumes in the main window.

| Command | Effect |
| --- | --- |
| status | Show the countdown and lifetime focus count. This is the default. |
| start / pause | Start or resume / freeze the current interval. |
| reset | Restore the current interval to its full duration and stop. |
| skip | Move to a short break or back to focus without credit. |
| focus / short / long | Select and reset a phase. |
| set 25 5 15 | Set focus, short and long minutes (1–120 each). Reset the current interval. |
| watch | Follow changes live and sound a terminal bell at completion. |
| json | Print one snapshot. Phase 0 is focus, 1 short and 2 long. Times are milliseconds. |

After four completed focus sessions, Pulse selects a long break. Each new phase waits for Start. The gear changes durations and the speaker toggles the Mac chime. Leave the app or watch open for live alerts. With both closed, the next launch checks the saved deadline against the system clock. Sleep counts toward the interval. Changing the system clock can affect the countdown.

Data lives in `~/Library/Application Support/PulsePomodoro/timer.json`. Set `PULSE_HOME` to an alternate directory for isolated CLI sessions. Set `NO_COLOR=1` for plain output. If data is unreadable, quit both interfaces and move timer.json aside to start fresh.

## Releases

Push a new semantic version tag on a commit containing the release workflow. Both `v1.2.3` and `1.2.3` work. Tags such as `v1.2.3-rc.1` create GitHub prereleases.

```sh
git tag -a v1.2.3 -m "Pulse 1.2.3"
git push origin v1.2.3
```

GitHub Actions runs the build and tests on Apple silicon before publishing the [release](https://github.com/successkrisz/blood-pulse/releases). Each release includes a DMG, a standalone macOS arm64 CLI, and `SHA256SUMS.txt`. To verify both downloads, place all three files in one directory and run `shasum -a 256 -c SHA256SUMS.txt` there.

Open the DMG and drag Pulse to Applications. To use the standalone CLI, make the downloaded file executable with `chmod +x pulse-v1.2.3-macos-arm64`, substituting your version. The builds use ad-hoc signing and have no Apple notarization. macOS may block downloaded builds.

For a local packaging check after `make`, run `bash scripts/package-macos.sh v1.2.3`. It writes to `build/releases/v1.2.3/` without creating a tag or publishing anything.

## Blood by Kit Langton

The pun goes all the way down to the compiler. [Blood](https://blood-lang.org/), by [Kit Langton](https://github.com/kitlangton), is a memory-safe programming language with typed effects, a native UI library, and no garbage collector.

Want to see what Blood looks like? Start with [the timer](main.blood). The same code decides when you’ve earned a long break whether you press Space in the Mac app or type `pulse start` in Terminal. Even the [waves and bubbles](reservoir.blood) are drawn in Blood.

Pulse uses [Blood 0.0.19](https://github.com/anomalyco/blood/releases/tag/v0.0.19). The language is still in early development, so use that version if you’re building along.

## Build and test

Use Apple command line tools and [Blood](https://blood-lang.org/) 0.0.19. Make prefers the workspace compiler at `.tools/.blood/bin/blood`, then looks on PATH. The first build requires network access to fetch the official Blood UI dependencies pinned in `package.lock`.

```sh
make
make test
```

Run `make test-status` from a logged-in Mac session to check native menu bar registration, countdown formatting, and control actions. It uses a temporary status item and leaves your saved timer untouched.

The build uses local ad-hoc signing and requires no Swift compiler. The executable detects the app bundle at launch. In the Mac app it opens a Blood `ui.Window` and runs the timer in-process. In a terminal it runs the CLI.

| File | Responsibility |
| --- | --- |
| `main.blood` | Shared timer logic, state transactions, CLI and application entry point |
| `gui.blood` | Blood UI scene, event handling, drawing schedule and state synchronization |
| `panel.blood` | Native controls, accessibility labels, keyboard shortcuts, dial ticks and settings |
| `reservoir.blood` | Retina background, glass, liquid animation and bubbles |
| `mac/system.m` | macOS menu bar item, bundle detection, window flags, sound preferences, Reduce Motion and alerts |
| `host.c` | Clock, sleep, terminal detection, file locking and atomic replacement |

The Blood tests exercise the timer and native scene with a headless window. The CLI integration suite uses a temporary directory, including intentional invalid input and damaged data cases.
