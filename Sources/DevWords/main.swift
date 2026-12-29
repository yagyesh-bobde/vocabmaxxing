import AppKit

let controller = AppController()
NSApplication.shared.delegate = controller
NSApp.setActivationPolicy(.accessory) // menu bar only, no Dock icon
NSApp.run()
