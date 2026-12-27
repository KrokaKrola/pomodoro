# Pomodoro

A native pomodoro timer for macOS, written in SwiftUI.

- Focus sessions with short and long breaks, custom presets and task labels
- Statistics: weekly chart, calendar, day streak, time per task
- Menu bar timer, Live Activity, Today widget, Shortcuts actions and a global hot key
- Optional pause when you step away, Do Not Disturb and full-screen breaks

Requires macOS 27.3 and Xcode to build.

## Build

```sh
./build.sh            # build a release app
./build.sh --test     # run the tests
./build.sh --install  # build, then replace and reopen /Applications/Pomodoro.app
```

Data is stored in `~/Library/Application Support/com.pomodoro.mac`. Set `POMODORO_DATA_DIR` to use another folder during development.
