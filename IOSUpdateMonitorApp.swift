import SwiftUI
import AppKit

private final class MonitorApplicationDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

@main
struct IOSUpdateMonitorApp: App {
    @NSApplicationDelegateAdaptor(MonitorApplicationDelegate.self) private var appDelegate
    @StateObject private var viewModel = DashboardViewModel()
    @StateObject private var downloadManager = FirmwareDownloadManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(viewModel)
                .environmentObject(downloadManager)
                .frame(minWidth: 900, minHeight: 620)
        }
        .windowStyle(.hiddenTitleBar)
    }
}
