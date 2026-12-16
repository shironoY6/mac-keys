/* extension.js */
// mac-keys — Mac-style hotkey front-end for the omarchy-scrolling-tile
// engine. It performs no tiling: every press writes one command to the
// engine's hooks dir (~/.config/<targetUuid>/hooks/command.json), consumed by
// the engine's 100 ms poll. Super is the modifier for every binding. Plain
// Super+arrow is left free on purpose: Cinnamon's window snapping owns it,
// so the strip hotkeys use modifier variants (Shift/Alt/Control).

const Settings = imports.ui.settings;
const { MacKeys } = require('./hotkeys');

const UUID = 'mac-keys@shirono';

const SETTINGS_KEYS = [
    'targetUuid',
    'focusLeftHotkey', 'focusRightHotkey',
    'swapLeftHotkey', 'swapRightHotkey',
    'growLeftHotkey', 'growRightHotkey',
    'shrinkLeftHotkey', 'shrinkRightHotkey',
    'scrollingToggleHotkey', 'revealEdgeHotkey', 'openTerminalHotkey',
    'tilingToggleHotkey', 'gapsToggleHotkey',
    'retileHotkey', 'resetHotkey',
    'floatToggleHotkey', 'defloatAllHotkey',
    'showStatusHotkey',
];

let settings = null;
let macKeys = null;

//
// Cinnamon extensions lifecycle functions
//

function init() {
}

function enable() {
    const bindTarget = Object.create(null);
    macKeys = new MacKeys(() => settings?.settingsData || Object.create(null));
    settings = new Settings.ExtensionSettings(bindTarget, UUID);

    for (const k of SETTINGS_KEYS) {
        settings.bindProperty(Settings.BindingDirection.IN, k, k, () => {
            if (macKeys) macKeys.enable();
        });
    }

    macKeys.enable();
}

function disable() {
    if (macKeys) macKeys.disable();
    settings = null;
    macKeys = null;
}
/* extension.js END */