import SwiftUI
import SwiftData

struct ContentView: View {
    @State private var path = NavigationPath()
    @Query private var items: [GuiWuItem]

    var body: some View {
        TabView {
            NavigationStack(path: $path) {
                HomeScreen(path: $path)
                    .navigationDestination(for: String.self) { dest in
                        if dest == "add" {
                            AddEditScreen(path: $path, itemToEdit: nil)
                        } else {
                            let item = items.first { $0.id == dest }
                            AddEditScreen(path: $path, itemToEdit: item)
                        }
                    }
            }
            .tabItem {
                Label("首页", systemImage: "house")
            }

            StatScreen(items: items)
                .tabItem {
                    Label("统计", systemImage: "chart.pie")
                }
        }
    }
}

#Preview {
    ContentView()
}
