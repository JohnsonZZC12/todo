import SwiftUI
import SwiftData

// MARK: - ContentView (Root Router)

struct ContentView: View {
    @EnvironmentObject private var authVM: AuthViewModel
    @EnvironmentObject private var taskVM: TaskViewModel

    var body: some View {
        Group {
            if authVM.screen == .authenticated {
                MainTabView()
            } else {
                AuthView()
            }
        }
        .environmentObject(authVM)
        .environmentObject(taskVM)
    }
}

// MARK: - MainTabView

struct MainTabView: View {
    @EnvironmentObject private var taskVM: TaskViewModel

    var body: some View {
        TabView {
            TaskListView()
                .tabItem {
                    Label("Today", systemImage: "checkmark.circle")
                }

            CalendarStatsView()
                .tabItem {
                    Label("Calendar", systemImage: "calendar")
                }

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape")
                }
        }
    }
}

#Preview {
    let container = try! ModelContainer(for: TodoTask.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    return ContentView()
        .environmentObject(AuthViewModel())
        .environmentObject(TaskViewModel(modelContext: container.mainContext))
        .modelContainer(container)
}
