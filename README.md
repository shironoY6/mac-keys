# mac-keys

Mac-style hotkey front-end for the
[omarchy-scrolling-tile](https://github.com/shironoY6/omarchy-scrolling-tile)
scrolling-strip tiling engine. Super is the modifier for every binding —
which physical key that is depends on your keyboard. It performs no tiling itself:
every press writes one JSON command to the engine's hooks dir
(`~/.config/<targetUuid>/hooks/command.json`, default target
`omarchy-scrolling-tile@shirono`), consumed by the engine's 100 ms poll with a
10 s stale guard, so a press during a reload cannot fire later.

Plain `Super+arrow` is deliberately NOT used: Cinnamon's window snapping owns
it. The strip hotkeys are the modifier variants:

| action | default |
|---|---|
| focus neighbor | `<Super><Shift>Left/Right` |
| swap order with neighbor | `<Super><Alt>Left/Right` |
| grow / shrink focused width | `<Super><Control>Left/Right` / `<Super><Control><Shift>Left/Right` |
| toggle scrolling strip | `<Super>l` |
| reveal edge (one press) | `<Super><Control>r` |
| open terminal | `<Super>Return` |
| toggle tiling / gaps | `<Super>t` / `<Super>g` |
| force retile / reset | `<Super><Shift>t` / `<Super><Shift>r` |
| float / defloat | `<Super>v` / `<Super><Shift>v` |
| show status | `<Super><Shift>s` |

These match hyprmon's current defaults, so the muscle memory carries over —
one exception: show status is `<Super><Shift>s`, following the engine's own
default (hyprmon uses `<Super>h` there).

## One hotkey owner at a time

The engine must be enabled (it receives the commands), but its OWN built-in
hotkeys must be off while mac-keys runs: the two default to the same combos —
the engine's swap is mac-keys' focus and vice versa — and Cinnamon gives one
owner per combo, dropping the second registration silently. `./install.sh`
detects this and offers to flip the engine's `enableHotkeys` off for you
(`--engine-keyless` to force it non-interactively, `--keep-engine-hotkeys`
to leave it alone). You can also uncheck "Register the strip hotkeys" in the
engine's Configure dialog, or install the engine with `./install.sh
--no-hotkeys`. Every binding here is rebindable in mac-keys' own settings.

Commands sent while the engine is off are dropped by the stale guard (or land
on its next load within 10 s).

## Install

1. Clone or download this folder.
2. `./install.sh` — copies into Cinnamon's extensions dir and enables it
   (`--symlink` for dev mode, `--remove` to uninstall). The installer also
   runs the hotkey-owner guard above.
3. Restart Cinnamon (X11): `cinnamon --replace`.
4. `targetUuid` in the settings only matters if you renamed the engine; the
   default `omarchy-scrolling-tile@shirono` is right for the stock engine.

## License & attribution

GPL-3.0 — see [LICENSE](LICENSE). The hotkey defaults follow
[hyprmon](https://github.com/og-yona/hyprmon) by og-yona. Companion front-end
to [omarchy-scrolling-tile](https://github.com/shironoY6/omarchy-scrolling-tile),
modified and extended by shirono, 2026.