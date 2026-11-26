# App Shortcuts

A single bar button for the [Omarchy](https://omarchy.org) Quattro shell that opens a
searchable panel of app shortcuts. Add and remove shortcuts from inside the panel; the
list is just a setting, so nothing is installed or uninstalled.

Plugin id: `shaun.app-shortcuts`

## What it does

- One bar button; click it for the shortcuts panel, type to filter, click a row to launch.
- **Manage** mode lists applications from your installed desktop entries and adds them
  with a single click; a confirm step protects against accidental removal.
- Every shortcut gets its icon from the desktop entry, with a glyph fallback for apps
  without art — and undecodable icon paths (an AppImage, say) hide gracefully instead of
  breaking the row.

## How it works

The shortcut list lives in this widget's `apps` setting inside `~/.config/omarchy/shell.json`,
the same settings store every other bar widget uses. Launching strips desktop-entry field
codes (`%U`, `%F`, …) and runs the command through the bar's plain command runner. Browse
sources are the standard `.desktop` application dirs.

## Install

```sh
omarchy plugin add https://github.com/a77lic7ion/omarchy-app-shortcuts.git --enable
```

If the button is not already on the bar, add `shaun.app-shortcuts` to a section of
`bar.layout` in `~/.config/omarchy/shell.json` and run `omarchy restart shell`.

## Usage

| Action | How |
| --- | --- |
| Open the panel | Click the bar button |
| Filter shortcuts | Type in the search field |
| Launch an app | Click its row |
| Add a shortcut | Open the panel, enter **Manage**, pick an app, click the `+` |
| Remove a shortcut | Open the panel, enter **Manage**, click the `✕`, confirm |
| Close | `Escape`, or click elsewhere |

## Remove

```sh
omarchy plugin disable shaun.app-shortcuts
omarchy plugin remove shaun.app-shortcuts
```

Then remove the id from `plugins[]` and `bar.layout` in `~/.config/omarchy/shell.json` if
it is still there, and restart the shell. Shortcuts themselves are only settings: delete
the widget's `apps` entry from `shell.json` if you want them gone too.

## Requirements

- Omarchy with the Quattro shell (bar-widget kind).
- Applications to launch from standard `.desktop` entries. No external packages.

## Notes on what it touches

- **Files written**: `~/.config/omarchy/shell.json`, only when you add, remove or reorder
  a shortcut in the panel.
- **Commands run**: whatever you put on the shortcut rows — your own list, launched only
  when you click. No privileged commands, no telemetry, no network.

## License

MIT — see [LICENSE](LICENSE).
