import SwiftUI

@main
struct HermesMacApp: App {
    @State private var store = WatchStore()

    var body: some Scene {
        WindowGroup {
            ContentView(store: store)
                .frame(minWidth: 1040, minHeight: 680)
        }
        .commands {
            CommandGroup(after: .newItem) {
                Button("Rescan Bonjour Watches") {
                    store.restartDiscovery()
                }
                .keyboardShortcut("r", modifiers: [.command, .shift])

                if let watch = store.selectedWatch, watch.isOnline {
                    Divider()
                    Button("Refresh Selected Watch") {
                        Task { await store.refreshWatch(watch) }
                    }
                    .keyboardShortcut("r", modifiers: .command)

                    Button("Restart Watch Carousel (Respring)") {
                        Task { await store.respring(watch) }
                    }
                }
            }
        }
    }
}
