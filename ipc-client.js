/* ipc-client.js */
// mac-keys command dispatcher: writes one JSON command into the engine's
// hooks dir (~/.config/<targetUuid>/hooks/command.json). The engine consumes
// the file once on its next poll (100 ms) and deletes it. Every command
// carries `ts` (epoch ms) so the engine's stale guard (10 s) drops presses
// that happened while the engine was reloading.

const Gio = imports.gi.Gio;
const GLib = imports.gi.GLib;

class IpcClient {
    #targetUuid;

    constructor(targetUuid) {
        this.#targetUuid = String(targetUuid || '').trim();
    }

    setTarget(uuid) {
        const u = String(uuid || '').trim();
        if (u) this.#targetUuid = u;
    }

    commandPath() {
        return `${GLib.get_user_config_dir()}/${this.#targetUuid}/hooks/command.json`;
    }

    // action: engine action name; extra: { dir, sign, monitor, ws, arg } object
    send(action, extra) {
        if (!this.#targetUuid) return false;

        const e = extra || Object.create(null);
        const parts = [`"action":"${action}"`, `"ts":${Date.now()}`, `"source":"mac-keys"`];
        for (const k in e) {
            const v = e[k];
            if (v === null || v === undefined) continue;
            if (typeof v === 'number' || typeof v === 'boolean') parts.push(`"${k}":${v}`);
            else parts.push(`"${k}":${JSON.stringify(String(v))}`);
        }
        const data = `{${parts.join(',')}}\n`;

        try {
            const dir = Gio.File.new_for_path(`${GLib.get_user_config_dir()}/${this.#targetUuid}/hooks`);
            if (!dir.query_exists(null)) dir.make_directory_with_parents(null);

            const file = Gio.File.new_for_path(this.commandPath());
            file.replace_contents(data, null, false, Gio.FileCreateFlags.REPLACE_DESTINATION, null);
            return true;
        } catch (e) {
            global.logError(`mac-keys: send '${action}' failed: ${e}`);
            return false;
        }
    }
}

module.exports = { IpcClient };
/* ipc-client.js END */