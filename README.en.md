# Unplugged

[中文](README.md)

**One click on the Dock icon toggles your Bluetooth speaker between "connected to this Mac" and "disconnected,
use the wired input" — and the icon itself shows which state you are in.**

<p>
  <img src="docs/state_bt.png" width="96" alt="Bluetooth">
  <img src="docs/state_wired.png" width="96" alt="Wired">
</p>

Many speakers have both Bluetooth and an AUX input. As soon as the Mac connects over Bluetooth, the speaker switches
to it, and getting back to the cable means digging into System Settings. Unplugged turns that into a Dock click:

- **Blue badge** = connected to this Mac. **Amber plug** = disconnected; the speaker uses its wired input (or your phone).
- The icon is a Dock tile plugin — the same mechanism Calendar uses to show the date. No running dot, never steals
  focus, and clicking it from a full-screen Space does **not** throw you back to the desktop.
- Fully local: no network, no admin rights, no blueutil.

## Install

Requires macOS 13+ and the Xcode Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/Mikey-Cai/Unplugged.git
cd Unplugged
./install.sh
```

On first launch it asks which **paired** Bluetooth device to toggle, and macOS asks for Bluetooth access once.
After that it starts in the background at login (without toggling).

## Shortcuts and settings

Use `~/Applications/Unplugged.app/Contents/MacOS/Unplugged` with one option at a time.

- `--disconnect` disconnects the selected device. Running it again leaves the device disconnected. It exits with 0 on success, 1 on failure or 2 if no device is configured.
- `--list` shows paired names and addresses. Keep this output private.
- `--set ADDRESS` saves an address from that list. Relaunch the resident app to apply it.

The selected address stays in local preferences. Status messages in `~/Library/Logs/Unplugged.log` omit device names and addresses. For a stable signing identity, set `SIGN_IDENTITY` locally before building. Use `./uninstall.sh` to remove the app and login agent.

See [AGENTS.md](AGENTS.md) for the architecture, Dock setup and troubleshooting.

## Limitations

- Controls only the Mac side of the link; if the speaker is busy with your phone, the Mac cannot take it over.
- One device at a time.

## License

MIT. Icons are drawn from SF Symbols; no third-party artwork included.
