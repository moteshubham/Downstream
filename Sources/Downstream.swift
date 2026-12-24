import SwiftUI

@main
struct Downstream: App {
    private let transfer = Transfer()
    private let queue = DownloadQueue()
    var body: some Scene {
        Window("Downstream", id: "main") {
            ContentView(model: transfer, queue: queue)
                .onDisappear { transfer.cancel(); queue.stop() }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in transfer.cancel(); queue.stop() }
        }
        .windowResizability(.contentSize)
        .windowStyle(.hiddenTitleBar)

        Window("Downstream Release Notes", id: "releases") {
            ReleaseNotes()
        }
        .windowResizability(.contentSize)
        .defaultLaunchBehavior(.suppressed)
    }
}
