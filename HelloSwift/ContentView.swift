import SwiftData
import SwiftUI

enum MainTab: Hashable {
    case home
    case stats
}

struct ContentView: View {
    let isICloudActive: Bool

    @Environment(\.scenePhase) private var scenePhase
    @Query private var items: [GuiWuItem]

    @State private var selectedTab: MainTab = .home
    @State private var homePath = NavigationPath()
    @State private var statPath = NavigationPath()
    @State private var authManager = BiometricAuthManager.shared
    @State private var router = DeepLinkRouter.shared
    @State private var prefs = AppPreferences.shared

    private var widgetSyncFingerprint: String {
        let parts = items.map { item in
            "\(item.id):\(item.priceInCNY):\(item.resalePriceInCNY):\(item.statusRaw):\(item.formattedDate)"
        }.sorted()
        return "\(prefs.themePreset.rawValue)|\(prefs.isPrivacyModeEnabled)|\(parts.joined(separator: ";"))"
    }

    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                Tab("首页", systemImage: "house", value: MainTab.home) {
                    NavigationStack(path: $homePath) {
                        HomeScreen(path: $homePath, isICloudActive: isICloudActive)
                            .navigationDestination(for: AppRoute.self) { route in
                                destinationView(for: route, path: $homePath)
                            }
                    }
                }

                Tab("统计", systemImage: "chart.pie", value: MainTab.stats) {
                    NavigationStack(path: $statPath) {
                        StatScreen(path: $statPath)
                            .navigationDestination(for: AppRoute.self) { route in
                                destinationView(for: route, path: $statPath)
                            }
                    }
                }
            }
            .tint(GuiWuTheme.accent)
            .tabBarMinimizeBehavior(.onScrollDown)

            if authManager.isLocked {
                PrivacyLockOverlay(authManager: authManager)
                    .transition(.opacity)
                    .zIndex(100)
            }
        }
        .tint(GuiWuTheme.accent)
        .preferredColorScheme(prefs.appearanceMode.colorScheme)
        .animation(.easeInOut(duration: 0.24), value: authManager.isLocked)
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .background {
                authManager.lockIfEnabled()
            } else if newPhase == .active {
                Task {
                    _ = await ExchangeRateService.refreshDailyIfNeeded()
                }
            }
        }
        .task {
            _ = await ExchangeRateService.refreshDailyIfNeeded()
        }
        .onChange(of: router.pendingOpenAddScreen) { _, shouldOpen in
            if shouldOpen {
                selectedTab = .home
                homePath.append(AppRoute.add)
                router.pendingOpenAddScreen = false
            }
        }
        .onOpenURL { url in
            if url.scheme == "guiwuben" && url.host == "add" {
                selectedTab = .home
                homePath.append(AppRoute.add)
            }
        }
        .task(id: widgetSyncFingerprint) {
            WidgetSnapshotStore.update(
                from: items,
                isPrivacyMasked: prefs.isPrivacyModeEnabled
            )
        }
    }

    @ViewBuilder
    private func destinationView(for route: AppRoute, path: Binding<NavigationPath>) -> some View {
        switch route {
        case .add:
            AddEditScreen(itemToEdit: nil)
        case .edit(let itemId):
            let item = items.first { $0.id == itemId }
            AddEditScreen(itemToEdit: item)
        case .detail(let itemId):
            ItemDetailScreen(itemId: itemId, path: path)
        case .category(let category):
            CategoryItemsScreen(category: category, path: path)
        }
    }
}

#Preview {
    ContentView(isICloudActive: false)
        .modelContainer(for: GuiWuItem.self, inMemory: true)
}
