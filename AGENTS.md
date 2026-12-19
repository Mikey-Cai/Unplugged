# Unplugged development notes

The Dock icon toggles one paired device. Keep device selection in local preferences.
The `--list` command displays private names and addresses. Use it only with the owner's
permission and keep its output out of issues, screenshots, tests and commits.
Use `--disconnect` for a repeatable switch to wired input. It never starts a new connection.

## How it works

```
Dock item (Unplugged.app)            Dock process (com.apple.dock.external.extra.*)
   │ click → "reopen" event               │ loads Contents/PlugIns/StateTile.docktileplugin
   ▼                                      ▼
Unplugged (resident, policy .prohibited) ──distributed notifications──▶ StateTile redraws the Dock icon
   │ IOBluetoothDevice open/closeConnection    io.github.mikey-cai.unplugged.state.bt / .state.wired
   │ connect/disconnect notifications + 5 s poll    (.query = tile asks for the current state)
```

- `Sources/Unplugged/main.swift` — the resident app. Device address lives in
  `defaults read io.github.mikey-cai.unplugged DeviceAddress` (set with `--set ADDRESS`, or picked
  in a dialog on first launch). Logs go to `~/Library/Logs/Unplugged.log`.
- `Sources/StateTile/StateTile.m` — the Dock tile plugin (same mechanism Calendar uses for the date). It only
  swaps between two PNGs in its Resources.
- `scripts/make-icons.swift` — draws the icons from SF Symbols. Replace with the user's art if they want.
- `build.sh` / `install.sh` / `uninstall.sh` — no package manager, only Xcode Command Line Tools.

## Troubleshooting

| Symptom | Cause | Fix |
| --- | --- | --- |
| Dock icon never changes | The Dock persistent-apps entry has `dock-extra = 0`; the Dock only hosts tile plugins for `dock-extra = 1`. Dragging an app into the Dock or a plain `defaults write` can give 0. | `defaults export com.apple.dock -`, set `dock-extra` to 1 for the item, import, `killall Dock`. `install.sh` writes it correctly. |
| Dock icon never changes (2) | Plugin `Info.plist` missing `CFBundleInfoDictionaryVersion`, `CFBundleVersion`, `CFBundleSupportedPlatforms` or `NSPrincipalClass`; or LaunchServices has a stale record. | Keep those keys; run `lsregister -f` on the app after rebuilding. |
| Plugin did not load | We had `LSUIElement` in the app's Info.plist while debugging. | Leave `LSUIElement`/`LSBackgroundOnly` out; the app sets `.prohibited` at runtime. |
| Black "running" dot under the icon | The app was `.accessory` / foreground. | Use `.prohibited`. |
| Clicking the icon from a full-screen Space jumps back to the desktop | Activating the app switches Spaces. | `.prohibited` apps cannot be activated. |
| Dot comes back after a click | macOS temporarily turns the process into a foreground app when its Dock icon is clicked. | Re-assert `.prohibited` in `applicationShouldHandleReopen` and `applicationDidBecomeActive` (already done). |
| Bluetooth permission asked again after every rebuild | Ad-hoc signatures change on every build. | Sign with a stable identity: `SIGN_IDENTITY="$IDENTITY" ./build.sh`. Running the bare binary from a terminal is killed by TCC; keep it inside the app bundle. |
| "Could not connect" | The device is connected to another host (phone), or off. Unplugged only controls the Mac side of the link. | Expected; tell the user. |

## Conventions

- Keep it dependency-free and small. Comments explain *why*, not what.
- Strings shown to the user go through `L(zh, en)`; keep both languages.
- Bundle IDs and notification names share the `io.github.mikey-cai.unplugged` prefix. If you fork, change the
  prefix in `main.swift`, `StateTile.m`, both Info.plists, the build and installation scripts, the uninstaller and the docs together.
- Manual checks on a dedicated test system with permission: `--list`, first-launch picker, click toggles both ways, icon follows, no dot, no Space jump,
  reboot → agent relaunches with `--background` and does not toggle.
