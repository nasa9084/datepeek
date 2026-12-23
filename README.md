# Datepeek

An iOS app that shows today's date and day of the week in Control Center.

- **Control** (Control Center, Lock Screen, Action button): at the smallest Control Center size only a control's symbol is shown, so the date is drawn into a custom symbol, one for each day of the month and weekday (`Resources/DateSymbols.xcassets`, 31 × 7 in Japanese and in English). Larger sizes also show the date and the weekday as text.
- **Widget** (Home Screen and Lock Screen): today's date. Its timeline ends at midnight, and each new timeline also asks Control Center to reload the control, since controls have no timeline of their own.
- **Shortcuts action** (Refresh the Date): updates both. The system decides when controls and widgets update on their own, so an automation that runs this at 0:00 is the way to have the date change at midnight.

Support site: https://datepeek.web-apps.tech/ (built from `website/`).

## Layout

| Path | What |
| --- | --- |
| `Sources/App` | The app: today's date and how to add the control |
| `Sources/Widgets` | Widget extension: the control and the widget |
| `Sources/Shared` | Code built into both (`DayInfo`, the widget view) |
| `Resources/DateSymbols.xcassets` | The date symbols, written by `tools/make-symbols.py` |
| `Resources/Fonts` | LINE Seed JP Bold (SIL OFL 1.1), used for the symbols and the app |
| `tools/` | Scripts that write the symbols and the app icon |

## Build

The Xcode project is generated with [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```sh
xcodegen generate
open Datepeek.xcodeproj
```

To change the symbols or the icon, edit the script and run it again (`pip install fonttools pillow numpy`):

```sh
python3 tools/make-symbols.py
python3 tools/make-icon.py
```

## CI

- `build.yml`: unsigned build, checks of the built app and the string catalog, and the tests on a simulator.
- `testflight.yml`: signs and uploads to TestFlight (run by hand from `main`).
- `pages.yml`: publishes `website/` to GitHub Pages.
