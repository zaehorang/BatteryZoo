import AppKit

let application = NSApplication.shared    // App이 메뉴 막대 자리를 만들기 전에 있어야 한다. 없으면 macOS 15에서 바로 꺼진다.
let delegate = App()
application.delegate = delegate
application.setActivationPolicy(.accessory)
application.run()
