/* hotkeys.js */
// mac-keys front-end: registers the keybindings and dispatches each press as
// one command to the scrolling-strip engine through file IPC. No tiling logic
// lives here — the engine (targetUuid) owns the strip, the order, the widths.

const Main = imports.ui.main;
const { IpcClient } = require('./ipc-client');

class MacKeys {
    #getSettingsData;
    #ipc;

    // key id -> settings key -> engine action (+ extra payload fields)
    static BINDINGS = [
        ['mac-keys-focus-left', 'focusLeftHotkey', 'focus-neighbor', { dir: 'left' }],
        ['mac-keys-focus-right', 'focusRightHotkey', 'focus-neighbor', { dir: 'right' }],

        ['mac-keys-swap-left', 'swapLeftHotkey', 'swap-neighbor', { dir: 'left' }],
        ['mac-keys-swap-right', 'swapRightHotkey', 'swap-neighbor', { dir: 'right' }],

        ['mac-keys-grow-left', 'growLeftHotkey', 'resize-step', { sign: 1 }],
        ['mac-keys-grow-right', 'growRightHotkey', 'resize-step', { sign: 1 }],
        ['mac-keys-shrink-left', 'shrinkLeftHotkey', 'resize-step', { sign: -1 }],
        ['mac-keys-shrink-right', 'shrinkRightHotkey', 'resize-step', { sign: -1 }],

        ['mac-keys-toggle-scrolling', 'scrollingToggleHotkey', 'toggle-scrolling', null],
        ['mac-keys-reveal-edge', 'revealEdgeHotkey', 'reveal-edge', null],
        ['mac-keys-open-terminal', 'openTerminalHotkey', 'open-terminal', null],

        ['mac-keys-toggle-tiling', 'tilingToggleHotkey', 'toggle-tiling', null],
        ['mac-keys-toggle-gaps', 'gapsToggleHotkey', 'toggle-gaps', null],
        ['mac-keys-retile', 'retileHotkey', 'retile', null],
        ['mac-keys-reset-layout', 'resetHotkey', 'reset-layout', null],

        ['mac-keys-toggle-float', 'floatToggleHotkey', 'toggle-float', null],
        ['mac-keys-defloat-all', 'defloatAllHotkey', 'defloat-all', null],

        ['mac-keys-show-status', 'showStatusHotkey', 'show-status', null],
    ];

    constructor(getSettingsData) {
        this.#getSettingsData = getSettingsData;
        this.#ipc = new IpcClient(this.#targetUuid());
    }

    #targetUuid() {
        const sd = this.#getSettingsData ? (this.#getSettingsData() || Object.create(null)) : Object.create(null);
        return String(sd?.targetUuid?.value || '').trim();
    }

    disable() {
        for (const [id] of MacKeys.BINDINGS) {
            try { Main.keybindingManager.removeHotKey(id); } catch (e) {}
        }
    }

    enable() {
        this.disable();
        this.#ipc.setTarget(this.#targetUuid());

        const sd = this.#getSettingsData ? (this.#getSettingsData() || Object.create(null)) : Object.create(null);

        for (const [id, settingKey, action, extra] of MacKeys.BINDINGS) {
            const binding = String(sd?.[settingKey]?.value || '').trim();
            if (!binding) continue;

            const handler = () => {
                const uuid = this.#targetUuid();
                if (uuid) this.#ipc.setTarget(uuid);
                this.#ipc.send(action, extra);
            };

            try { Main.keybindingManager.addHotKey(id, binding, handler); } catch (e) {}
        }
    }
}

module.exports = { MacKeys };
/* hotkeys.js END */