#!/usr/bin/env bash
set -euo pipefail
# mac-keys installer (Cinnamon extension)
# File: install.sh
# Brief: Installs the Mac-style Cmd hotkey front-end for the
#        omarchy-scrolling-tile scrolling-strip engine.
#
# Usage:
#   ./install.sh                  # default: copy via rsync + enable
#   ./install.sh --copy           # same as default
#   ./install.sh --symlink        # dev mode: symlink repo into extensions dir
#   ./install.sh --engine-keyless # non-interactive: turn the engine's built-in
#                                 #   hotkeys off (recommended, see below)
#   ./install.sh --keep-engine-hotkeys
#                                 # leave the engine's enableHotkeys untouched
#   ./install.sh --remove         # uninstall: remove folder + gsettings entry
#   ./install.sh --help
#
# DUPLICATE LAW (why the question exists):
#   mac-keys and the engine's built-in hotkeys default to the SAME key
#   combos — mac-keys focus = engine swap, mac-keys swap = engine focus,
#   and the toggles are identical. Cinnamon gives ONE owner per combo;
#   the second registration is dropped (the losers fail silently). So
#   mac-keys + engine-hotkeys-on = half the keys do the wrong thing.
#   This installer asks before flipping the engine's enableHotkeys off —
#   the same spice-json seed the engine's own `install.sh --no-hotkeys`
#   writes. (mac-keys has no po/ of its own, so no translation step.)
#
# Notes:
# - After installing, restart Cinnamon (X11): `cinnamon --replace`
# - The guard covers the engine named by settings-schema.json's targetUuid
#   default (omarchy-scrolling-tile@shirono). If you retarget mac-keys at
#   another engine (e.g. hyprmon), turn THAT engine's hotkeys off by hand.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

MODE="copy"
ENGINE_HOTKEYS=""   # "" = ask (interactive) / skip (non-interactive); off|on = forced
REMOVE="0"

for arg in "$@"; do
  case "$arg" in
    --copy) MODE="copy" ;;
    --symlink|--link|--dev) MODE="symlink" ;;
    --engine-keyless|--no-engine-hotkeys) ENGINE_HOTKEYS="off" ;;
    --keep-engine-hotkeys) ENGINE_HOTKEYS="on" ;;
    --remove|--uninstall) REMOVE="1" ;;
    -h|--help)
      sed -n '1,33p' "$0"
      exit 0
      ;;
    *)
      echo "Unknown argument: $arg"
      echo "Run: $0 --help"
      exit 2
      ;;
  esac
done

if [[ ! -f "$SCRIPT_DIR/metadata.json" ]]; then
  echo "ERROR: metadata.json not found in: $SCRIPT_DIR"
  echo "Run this from the mac-keys folder."
  exit 1
fi

UUID="$(
  python3 - <<'PY' 2>/dev/null || true
import json
with open("metadata.json","r",encoding="utf-8") as f:
    print(json.load(f).get("uuid",""))
PY
)"
if [[ -z "$UUID" ]]; then
  echo "ERROR: could not read uuid from metadata.json"
  exit 1
fi

# The engine mac-keys drives by default: whatever settings-schema.json says.
ENGINE_UUID="$(
  python3 - <<'PY' 2>/dev/null || true
import json
with open("settings-schema.json","r",encoding="utf-8") as f:
    print(json.load(f).get("targetUuid",{}).get("default",""))
PY
)"
[[ -n "$ENGINE_UUID" ]] || ENGINE_UUID="omarchy-scrolling-tile@shirono"

DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
DEST_BASE="$DATA_HOME/cinnamon/extensions"
DEST="$DEST_BASE/$UUID"

# ---- gsettings helpers (enabled-extensions list) ----
gsettings_add_uuid() {
  python3 - "$UUID" <<'PY'
import ast, subprocess, sys
uuid = sys.argv[1]
out = subprocess.run(['gsettings', 'get', 'org.cinnamon', 'enabled-extensions'],
                     capture_output=True, text=True).stdout.strip()
try:
    lst = ast.literal_eval(out)
    if not isinstance(lst, list): lst = []
except Exception:
    lst = []
if uuid not in lst:
    lst.append(uuid)
    subprocess.run(['gsettings', 'set', 'org.cinnamon', 'enabled-extensions', str(lst)],
                   check=True)
    print(f"enabled-extensions += {uuid}")
else:
    print(f"already enabled: {uuid}")
PY
}

gsettings_remove_uuid() {
  python3 - "$UUID" <<'PY'
import ast, subprocess, sys
uuid = sys.argv[1]
out = subprocess.run(['gsettings', 'get', 'org.cinnamon', 'enabled-extensions'],
                     capture_output=True, text=True).stdout.strip()
try:
    lst = ast.literal_eval(out)
    if not isinstance(lst, list): lst = []
except Exception:
    lst = []
if uuid in lst:
    lst.remove(uuid)
    subprocess.run(['gsettings', 'set', 'org.cinnamon', 'enabled-extensions', str(lst)],
                   check=True)
    print(f"enabled-extensions -= {uuid}")
else:
    print(f"not in enabled-extensions: {uuid}")
PY
}

# ---- duplicate-hotkey guard ----
# Reads the engine's live enableHotkeys from its spice json (the store
# Cinnamon's Configure dialog writes, and the engine's own installer seeds).
engine_hotkeys_state() {
  python3 - "$ENGINE_UUID" <<'PY'
import json, os, sys
uuid = sys.argv[1]
path = os.path.expanduser(f"~/.config/cinnamon/spices/{uuid}/{uuid}.json")
if not os.path.exists(path):
    print("unset"); raise SystemExit
try:
    data = json.load(open(path, encoding="utf-8"))
except Exception:
    print("unset"); raise SystemExit
v = (data.get("enableHotkeys") or {}).get("value", True)
print("true" if v else "false")
PY
}

seed_engine_keyless() {
  mkdir -p "$HOME/.config/cinnamon/spices/$ENGINE_UUID"
  python3 - "$ENGINE_UUID" <<'PY'
import json, os, sys
uuid = sys.argv[1]
path = os.path.expanduser(f"~/.config/cinnamon/spices/{uuid}/{uuid}.json")
data = {}
if os.path.exists(path):
    try:
        with open(path, 'r', encoding='utf-8') as f:
            data = json.load(f)
    except Exception:
        data = {}
entry = data.get('enableHotkeys')
if not isinstance(entry, dict):
    entry = {}
entry['type'] = 'checkbox'
entry.setdefault('default', True)
entry['value'] = False
data['enableHotkeys'] = entry
with open(path, 'w', encoding='utf-8') as f:
    json.dump(data, f, indent=4)
print(f"engine built-in hotkeys: OFF (seeded enableHotkeys=false in {path})")
PY
}

engine_enabled() {
  python3 - "$ENGINE_UUID" <<'PY'
import ast, subprocess, sys
uuid = sys.argv[1]
out = subprocess.run(['gsettings', 'get', 'org.cinnamon', 'enabled-extensions'],
                     capture_output=True, text=True).stdout.strip()
try:
    lst = ast.literal_eval(out)
    print("yes" if uuid in (lst if isinstance(lst, list) else []) else "no")
except Exception:
    print("no")
PY
}

guard_engine_hotkeys() {
  if [[ ! -e "$DEST_BASE/$ENGINE_UUID" && ! -L "$DEST_BASE/$ENGINE_UUID" ]]; then
    echo "Guard: engine $ENGINE_UUID is not installed here — nothing to guard;"
    echo "       mac-keys delivers its commands whenever that engine appears."
    return 0
  fi
  if [[ "$(engine_enabled)" != "yes" ]]; then
    echo "Guard: engine $ENGINE_UUID is installed but not enabled — no hotkey"
    echo "       conflict now. If you enable it later with its built-in hotkeys"
    echo "       on, run this installer again (or use its --no-hotkeys)."
    return 0
  fi
  local state
  state="$(engine_hotkeys_state)"
  # "unset" = no spice json yet = schema default = ON -> still a conflict.
  if [[ "$state" == "false" ]]; then
    echo "Guard: engine built-in hotkeys already off — mac-keys owns the combos."
    return 0
  fi
  case "$ENGINE_HOTKEYS" in
    off)
      seed_engine_keyless ;;
    on)
      echo "Guard: SKIPPED by --keep-engine-hotkeys. The engine's built-in"
      echo "       hotkeys are ON and collide with mac-keys' defaults — one owner"
      echo "       per combo, so expect dropped registrations. Revisit via the"
      echo "       engine's Configure dialog if keys misbehave." ;;
    "")
      if [[ -t 0 ]]; then
        echo "Guard: the engine's built-in hotkeys are ON and use the same"
        echo "       default combos as mac-keys (focus/swap inverted, toggles"
        echo "       identical). One owner per combo — the losers are dropped."
        read -r -p "Turn the engine's built-in hotkeys OFF? (recommended) [Y/n] " ans
        ans="${ans:-Y}"
        if [[ "$ans" =~ ^[Yy]$ ]]; then
          seed_engine_keyless
        else
          echo "Guard: left the engine's hotkeys ON — expect collisions."
        fi
      else
        echo "Guard: engine built-in hotkeys are ON and collide with mac-keys',"
        echo "       but this run is non-interactive — left untouched. Re-run"
        echo "       with --engine-keyless (flip off) or --keep-engine-hotkeys."
      fi ;;
  esac
}

# ---- uninstall ----
if [[ "$REMOVE" == "1" ]]; then
  if [[ -e "$DEST" || -L "$DEST" ]]; then
    echo "Removing: $DEST"
    rm -rf "$DEST"
    echo "Removed."
  else
    echo "Nothing to remove at: $DEST"
  fi
  gsettings_remove_uuid
  echo "Repo and user settings/config are untouched."
  echo "(The engine's enableHotkeys state is NOT changed by removal — if this"
  echo " install flipped it off and you want the built-in hotkeys back, use the"
  echo " engine's Configure dialog or its install.sh without --no-hotkeys.)"
  exit 0
fi

# ---- install ----
mkdir -p "$DEST_BASE"

echo "Repo:  $SCRIPT_DIR"
echo "UUID:  $UUID"
echo "Dest:  $DEST"
echo "Mode:  $MODE"

if [[ "$MODE" == "symlink" ]]; then
  rm -rf "$DEST"
  ln -s "$SCRIPT_DIR" "$DEST"
  echo "Symlink created."
else
  mkdir -p "$DEST"
  rsync -a --delete \
    --exclude '.git/' \
    --exclude '.github/' \
    --exclude '.vscode/' \
    --exclude '*.swp' \
    --exclude '*~' \
    "$SCRIPT_DIR/" "$DEST/"
  echo "Files copied."
fi

guard_engine_hotkeys
gsettings_add_uuid

cat <<EOF

Next steps:
1) Restart Cinnamon (X11): cinnamon --replace
   (or toggle the extension in System Settings -> Extensions)
   The enableHotkeys flip (if any) also needs this restart to take effect.

2) Configure:
   System Settings -> Extensions -> "mac-keys" -> Configure
   (targetUuid + per-action keybindings; defaults follow hyprmon)

Installed to:
  $DEST

EOF

# ---- Optional Cinnamon restart prompt (X11 only, interactive only) ----
SESSION_TYPE="${XDG_SESSION_TYPE:-unknown}"
can_restart="0"
if [[ "$SESSION_TYPE" == "x11" ]] && command -v cinnamon >/dev/null 2>&1; then
  can_restart="1"
fi

if [[ -t 0 ]]; then
  if [[ "$can_restart" == "1" ]]; then
    echo "Cinnamon session type: $SESSION_TYPE"
    read -r -p "Restart Cinnamon now? [y/N] " ans
    ans="${ans:-N}"
    if [[ "$ans" =~ ^[Yy]$ ]]; then
      echo "Restarting Cinnamon (X11) ..."
      nohup cinnamon --replace >/tmp/mac-keys-cinnamon-replace.log 2>&1 &
      disown || true
      echo "Requested Cinnamon restart. Log: /tmp/mac-keys-cinnamon-replace.log"
    else
      echo "Skipped. If needed: cinnamon --replace"
    fi
  else
    echo "Cinnamon restart not offered (session type: $SESSION_TYPE)."
  fi
else
  echo "Non-interactive install: skipping Cinnamon restart prompt."
fi