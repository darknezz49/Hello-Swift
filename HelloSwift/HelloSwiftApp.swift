import SwiftUI
import SwiftData

@main
struct HelloSwiftApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: GuiWuItem.self)
    }
}
