import SwiftData
import SwiftUI

@main
struct HelloSwiftApp: App {
    private let container: ModelContainer
    private let isICloudActive: Bool

    init() {
        let schema = Schema([GuiWuItem.self])
        var cloudActive = false

        if AppPreferences.shared.iCloudSyncEnabled {
            let cloudConfig = ModelConfiguration(
                "GuiWuStore",
                schema: schema,
                cloudKitDatabase: .automatic
            )
            if let cloudContainer = try? ModelContainer(for: schema, configurations: [cloudConfig]) {
                self.container = cloudContainer
                cloudActive = true
                self.isICloudActive = cloudActive
                return
            }
        }

        let localConfig = ModelConfiguration(
            "GuiWuStore",
            schema: schema,
            cloudKitDatabase: .none
        )
        do {
            self.container = try ModelContainer(for: schema, configurations: [localConfig])
        } catch {
            // Fallback to in-memory container rather than crashing on schema mismatch
            let fallback = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            self.container = try! ModelContainer(for: schema, configurations: [fallback])
        }
        self.isICloudActive = cloudActive
    }

    var body: some Scene {
        WindowGroup {
            ContentView(isICloudActive: isICloudActive)
        }
        .modelContainer(container)
    }
}
