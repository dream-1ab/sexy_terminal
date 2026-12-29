// Copyright 2014 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }

  var engine: FlutterEngine?
  private var windowChromeChannel: FlutterMethodChannel?

  override func applicationDidFinishLaunching(_ notification: Notification) {
    engine = FlutterEngine(name: "project", project: nil)
    engine?.run(withEntrypoint:nil)
    RegisterGeneratedPlugins(registry: engine!)
    WindowDropInstaller.install(engine: engine!)
    installWindowChrome(engine: engine!)
  }

  private func installWindowChrome(engine: FlutterEngine) {
    let channel = FlutterMethodChannel(
      name: "reminal/window_chrome",
      binaryMessenger: engine.binaryMessenger
    )
    windowChromeChannel = channel
    channel.setMethodCallHandler { call, result in
      guard call.method == "configureWindowsControls" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let viewID = call.arguments as? Int64,
            let window = NSApplication.shared.windows.first(where: { window in
              guard let controller = window.contentViewController as? FlutterViewController
              else { return false }
              return controller.attached() && controller.viewIdentifier == viewID
            }) else {
        result(FlutterError(code: "view_not_found", message: "Flutter window not found", details: call.arguments))
        return
      }

      window.styleMask.insert(.fullSizeContentView)
      window.titleVisibility = .hidden
      window.titlebarAppearsTransparent = true
      if #available(macOS 11.0, *) {
        window.titlebarSeparatorStyle = .none
      }
      let content = window.contentView?.bounds.height ?? window.contentLayoutRect.height
      let headerHeight = max(30, content - window.contentLayoutRect.height)
      for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
        window.standardWindowButton(button)?.isHidden = true
      }
      result(headerHeight)
    }
  }
}
