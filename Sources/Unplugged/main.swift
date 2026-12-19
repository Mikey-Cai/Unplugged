// Unplugged — one click in the Dock toggles a Bluetooth speaker/headset between "connected to this Mac"
// and "disconnected" (so the device can fall back to its wired / AUX input, or to another host).
// The Dock icon itself shows the current state, drawn by Contents/PlugIns/StateTile.docktileplugin.
//
// Design notes (see AGENTS.md for the full story and the pitfalls):
// - The app stays resident with activation policy .prohibited: no running dot in the Dock, and clicking
//   the Dock icon from a full-screen Space does not drag you back to the desktop Space.
// - macOS temporarily turns the process into a foreground app when its Dock icon is clicked, so the
//   policy is re-asserted after every reopen/activation.
// - State changes are broadcast as distributed notifications; the Dock tile plugin listens and redraws.
import AppKit
import IOBluetooth

let defaults = UserDefaults(suiteName: "io.github.mikey-cai.unplugged") ?? .standard
let notePrefix = "io.github.mikey-cai.unplugged"
let logURL: URL = {
    let dir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs")
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    return dir.appendingPathComponent("Unplugged.log")
}()

func L(_ zh: String, _ en: String) -> String {
    (Locale.preferredLanguages.first ?? "en").hasPrefix("zh") ? zh : en
}

func log(_ msg: String, notify: Bool = false) {
    let f = DateFormatter(); f.dateFormat = "MM-dd HH:mm:ss"
    let line = "\(f.string(from: Date())) \(msg)\n"
    if let h = try? FileHandle(forWritingTo: logURL) { h.seekToEndOfFile(); h.write(line.data(using: .utf8)!); h.closeFile() }
    else { try? line.write(to: logURL, atomically: true, encoding: .utf8) }
    guard notify else { return }
    let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
    p.arguments = ["-e", "on run argv", "-e", "display notification (item 1 of argv) with title \"Unplugged\"",
                   "-e", "end run", msg]
    try? p.run()
}

func norm(_ s: String?) -> String { (s ?? "").uppercased().replacingOccurrences(of: ":", with: "-") }

func pairedDevices() -> [IOBluetoothDevice] {
    (IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice]) ?? []
}

final class App: NSObject, NSApplicationDelegate {
    var dev: IOBluetoothDevice!
    var connectNote: IOBluetoothUserNotification?
    var disconnectNote: IOBluetoothUserNotification?
    var shown: Bool?
    var busy = false
    let dnc = DistributedNotificationCenter.default()

    func applicationDidFinishLaunching(_ n: Notification) {
        let args = CommandLine.arguments
        if args.contains("--list") {
            for d in pairedDevices() { print("\(norm(d.addressString))  \(d.name ?? "?")  \(d.isConnected() ? "connected" : "")") }
            exit(0)
        }
        if let i = args.firstIndex(of: "--set") {
            guard i + 1 < args.count,
                  norm(args[i + 1]).range(of: "^[0-9A-F]{2}(-[0-9A-F]{2}){5}$", options: .regularExpression) != nil else {
                FileHandle.standardError.write(Data("Usage: Unplugged --set ADDRESS\n".utf8))
                exit(2)
            }
            defaults.set(norm(args[i + 1]), forKey: "DeviceAddress")
            print(L("设备已保存，重新启动后生效", "Device saved. Relaunch to apply."))
            exit(0)
        }
        // A shortcut may run more than once. Never reconnect or open a picker in this mode.
        if args.contains("--disconnect") {
            guard let address = defaults.string(forKey: "DeviceAddress"),
                  let device = IOBluetoothDevice(addressString: address) else {
                FileHandle.standardError.write(Data("Select a paired device first.\n".utf8))
                exit(2)
            }
            dev = device
            busy = true
            exit(disconnect() ? 0 : 1)
        }
        guard let address = defaults.string(forKey: "DeviceAddress") ?? chooseDevice(),
              let d = IOBluetoothDevice(addressString: address) else {
            log(L("没有选设备,退出", "No device selected, quitting"), notify: true)
            NSApp.terminate(nil); return
        }
        dev = d
        // The Dock tile plugin asks for the current state as soon as it loads.
        dnc.addObserver(forName: Notification.Name("\(notePrefix).query"), object: nil, queue: .main) { [weak self] _ in self?.announce() }
        connectNote = IOBluetoothDevice.register(forConnectNotifications: self, selector: #selector(connected(_:device:)))
        if dev.isConnected() { watchDisconnect(dev) }
        // Safety net: connect/disconnect notifications are occasionally missed; poll the cached state every 5 s.
        Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in self?.refresh() }
        refresh()
        if !args.contains("--background") { toggle() }
        backToBackground()
    }

    /// First run: let the user pick one of the paired Bluetooth devices.
    func chooseDevice() -> String? {
        let list = pairedDevices()
        guard !list.isEmpty else {
            log(L("没有已配对的蓝牙设备,先在系统设置里配对一次", "No paired Bluetooth devices. Pair your speaker in System Settings first."), notify: true)
            return nil
        }
        NSApp.setActivationPolicy(.accessory)
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = L("选择要切换的蓝牙设备", "Choose the Bluetooth device to toggle")
        alert.informativeText = L("以后点 Dock 图标就会连上/断开它。之后可用 `--set 地址` 更换。",
                                  "Clicking the Dock icon will connect/disconnect it. Change later with `--set ADDRESS`.")
        let popup = NSPopUpButton(frame: NSRect(x: 0, y: 0, width: 320, height: 26))
        for d in list { popup.addItem(withTitle: "\(d.name ?? "?")  (\(norm(d.addressString)))") }
        alert.accessoryView = popup
        alert.addButton(withTitle: L("确定", "OK"))
        alert.addButton(withTitle: L("取消", "Cancel"))
        defer { NSApp.setActivationPolicy(.prohibited) }
        guard alert.runModal() == .alertFirstButtonReturn else { return nil }
        let address = norm(list[popup.indexOfSelectedItem].addressString)
        defaults.set(address, forKey: "DeviceAddress")
        return address
    }

    // Click on the Dock icon.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        toggle()
        backToBackground()
        return false
    }

    func applicationDidBecomeActive(_ n: Notification) { backToBackground() }

    func backToBackground() {
        DispatchQueue.main.async {
            if NSApp.activationPolicy() != .prohibited { NSApp.setActivationPolicy(.prohibited) }
        }
    }

    @objc func connected(_ note: IOBluetoothUserNotification, device: IOBluetoothDevice) {
        guard norm(device.addressString) == norm(dev.addressString) else { return }
        watchDisconnect(device)
        refresh()
    }

    @objc func disconnected(_ note: IOBluetoothUserNotification, device: IOBluetoothDevice) {
        disconnectNote = nil
        refresh()
    }

    func watchDisconnect(_ d: IOBluetoothDevice) {
        disconnectNote?.unregister()
        disconnectNote = d.register(forDisconnectNotification: self, selector: #selector(disconnected(_:device:)))
    }

    func refresh() {
        let on = dev.isConnected()
        if shown == on { return }
        shown = on
        announce()
    }

    func announce() {
        let on = dev.isConnected()
        dnc.postNotificationName(Notification.Name(on ? "\(notePrefix).state.bt" : "\(notePrefix).state.wired"),
                                 object: nil, userInfo: nil, deliverImmediately: true)
    }

    func wait(_ want: Bool, _ secs: Double) -> Bool {
        let end = Date().addingTimeInterval(secs)
        while Date() < end {
            if dev.isConnected() == want { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        return dev.isConnected() == want
    }

    @discardableResult
    func disconnect() -> Bool {
        guard dev.isConnected() else { return true }
        dev.closeConnection()
        let ok = wait(false, 5)
        log(ok ? L("蓝牙已断开", "Bluetooth disconnected") : L("断开没成功", "Disconnect failed"), notify: true)
        return ok
    }

    func toggle() {
        if busy || dev == nil { return }
        busy = true
        defer { busy = false; refresh() }
        if dev.isConnected() {
            disconnect()
        } else {
            let r = dev.openConnection()
            log(r == kIOReturnSuccess && wait(true, 8)
                ? L("蓝牙已连上", "Bluetooth connected")
                : L("没连上:设备可能连着别的主机,或者没开", "Could not connect: the device may be busy with another host, or off"), notify: true)
        }
    }
}

let app = NSApplication.shared
let delegate = App()
app.delegate = delegate
app.setActivationPolicy(.prohibited)
app.run()
