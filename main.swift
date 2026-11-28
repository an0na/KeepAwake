import AppKit
import Foundation

// ============================================================
//  KeepAwake — 状态栏屏幕常亮开关
//  纯 AppKit, 零依赖, 使用系统 caffeinate 实现
// ============================================================

enum PowerMode: Int {
    case displayOnly = 0   // 仅屏幕不睡: caffeinate -di
    case systemAlso  = 1   // 屏幕和系统都不休眠: caffeinate -dis
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!
    let defaults = UserDefaults.standard

    // caffeinate 子进程
    var process: Process?

    // 实际生效状态 (caffeinate 是否真的在跑), 与用户偏好 isOn 区分
    var caffeinateRunning: Bool = false

    // 状态
    var isOn: Bool {
        get { defaults.bool(forKey: "keepAwakeOn") }
        set { defaults.set(newValue, forKey: "keepAwakeOn") }
    }
    var mode: PowerMode {
        get { PowerMode(rawValue: defaults.integer(forKey: "keepAwakeMode")) ?? .displayOnly }
        set { defaults.set(newValue.rawValue, forKey: "keepAwakeMode") }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 无 Dock 图标
        NSApp.setActivationPolicy(.accessory)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.toolTip = "KeepAwake — 屏幕常亮开关"
        setIcon()

        rebuildMenu()

        // 若上次退出时处于开启状态, 恢复
        if isOn { startCaffeinate() }
    }

    // ---------- 状态栏图标: 代码绘制的模板图 (自动适配深浅色) ----------

    /// SF Symbols 方案 (Apple HIG 推荐): 系统原生符号, 自动模板渲染 + 光学对齐
    /// 开启: sun.max.fill (太阳, 亮着) / 关闭: moon.zzz.fill (月亮+Zz, 睡了)
    func makeMenuBarIcon(awake: Bool) -> NSImage? {
        NSImage(systemSymbolName: awake ? "sun.max.fill" : "moon.zzz.fill",
                accessibilityDescription: awake ? "屏幕常亮开启" : "屏幕常亮关闭")
    }

    func setIcon() {
        statusItem.button?.image = makeMenuBarIcon(awake: isOn)
    }

    func rebuildMenu() {
        let menu = NSMenu()
        menu.autoenablesItems = false

        // 主开关
        let toggle = NSMenuItem(title: isOn ? "关闭屏幕常亮" : "保持屏幕常亮",
                                action: #selector(toggleWake), keyEquivalent: "k")
        toggle.keyEquivalentModifierMask = []
        toggle.state = isOn ? .on : .off
        menu.addItem(toggle)
        menu.addItem(.separator())

        // 模式子菜单 (仅开启时有意义, 但始终可选)
        let modeItem = NSMenuItem(title: "防休眠范围", action: nil, keyEquivalent: "")
        let modeMenu = NSMenu()

        let d = NSMenuItem(title: "仅屏幕不熄灭", action: #selector(setModeDisplay), keyEquivalent: "1")
        d.keyEquivalentModifierMask = []
        d.state = mode == .displayOnly ? .on : .off
        modeMenu.addItem(d)

        let s = NSMenuItem(title: "屏幕 + 系统都不休眠", action: #selector(setModeSystem), keyEquivalent: "2")
        s.keyEquivalentModifierMask = []
        s.state = mode == .systemAlso ? .on : .off
        modeMenu.addItem(s)

        modeItem.submenu = modeMenu
        menu.addItem(modeItem)
        menu.addItem(.separator())

        // 开机自启
        let login = NSMenuItem(title: "开机自动启动", action: #selector(toggleLogin), keyEquivalent: "l")
        login.keyEquivalentModifierMask = []
        login.state = isLoginEnabled() ? .on : .off
        menu.addItem(login)

        menu.addItem(.separator())

        // 当前状态提示 (caffeinate 启动失败时如实显示, 不伪装成功)
        var statusText: String
        if isOn {
            statusText = caffeinateRunning
                ? "当前: 已开启 (\(mode == .displayOnly ? "仅屏幕" : "屏幕+系统"))"
                : "当前: 开启失败 (caffeinate 未运行)"
        } else {
            statusText = "当前: 已关闭"
        }
        let info = NSMenuItem(title: statusText, action: nil, keyEquivalent: "")
        info.isEnabled = false
        menu.addItem(info)

        menu.addItem(.separator())

        let quit = NSMenuItem(title: "退出 KeepAwake", action: #selector(quitApp), keyEquivalent: "q")
        quit.keyEquivalentModifierMask = [.command]
        menu.addItem(quit)

        statusItem.menu = menu
    }

    // ---------- caffeinate 管理 ----------

    func startCaffeinate() {
        stopCaffeinateProcess()
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/caffeinate")
        // caffeinate 语义: -d 防屏幕休眠, -i 防系统空闲休眠, -s 防 AC 电源下系统睡眠
        var args = ["-d"]                       // 仅屏幕不熄灭
        if mode == .systemAlso { args = ["-d", "-i", "-s"] }  // 屏幕 + 系统都不休眠
        p.arguments = args
        do {
            try p.run()
            process = p
            caffeinateRunning = true
        } catch {
            caffeinateRunning = false
        }
    }

    func stopCaffeinateProcess() {
        // 只终止自己拉起的进程, 绝不全局 pkill (会误杀其他程序的 caffeinate)
        if let p = process {
            if p.isRunning { p.terminate() }
            p.waitUntilExit()
        }
        process = nil
        caffeinateRunning = false
    }

    // ---------- 菜单动作 ----------

    @objc func toggleWake() {
        // 先改状态再刷新图标, 否则图标永远显示切换前的状态
        isOn.toggle()
        if isOn {
            startCaffeinate()
        } else {
            stopCaffeinateProcess()
        }
        setIcon()
        rebuildMenu()
    }

    @objc func setModeDisplay() {
        mode = .displayOnly
        if isOn { startCaffeinate() }
        rebuildMenu()
    }

    @objc func setModeSystem() {
        mode = .systemAlso
        if isOn { startCaffeinate() }
        rebuildMenu()
    }

    @objc func toggleLogin() {
        let dir = NSHomeDirectory() + "/Library/LaunchAgents"
        let path = dir + "/com.keepawake.menu.plist"
        let fm = FileManager.default
        if isLoginEnabled() {
            try? fm.removeItem(atPath: path)
            let p = Process(); p.executableURL = URL(fileURLWithPath: "/bin/launchctl")
            p.arguments = ["unload", path]; try? p.run(); p.waitUntilExit()
        } else {
            try? fm.createDirectory(atPath: dir, withIntermediateDirectories: true)
            let appPath = Bundle.main.bundlePath
            let plist = """
            <?xml version="1.0" encoding="UTF-8"?>
            <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
            <plist version="1.0">
            <dict>
                <key>Label</key><string>com.keepawake.menu</string>
                <key>ProgramArguments</key>
                <array><string>\(appPath)/Contents/MacOS/KeepAwake</string></array>
                <key>RunAtLoad</key><true/>
            </dict>
            </plist>
            """
            try? plist.write(toFile: path, atomically: true, encoding: .utf8)
        }
        rebuildMenu()
    }

    func isLoginEnabled() -> Bool {
        FileManager.default.fileExists(atPath: NSHomeDirectory() + "/Library/LaunchAgents/com.keepawake.menu.plist")
    }

    @objc func quitApp() {
        stopCaffeinateProcess()
        NSApp.terminate(nil)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
