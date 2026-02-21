import SwiftUI
import SwiftData

// MARK: - App Entry Point

@main
struct TodoAppApp: App {

    @StateObject private var authVM = AuthViewModel()

    // SwiftData model container for offline-first local persistence.
    // On first launch (no authenticated user) tasks are stored locally and
    // synced to the backend (Firestore) once the user signs in.
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([TodoTask.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(authVM)
                .environmentObject(TaskViewModel(modelContext: sharedModelContainer.mainContext))
                .onAppear {
                    Task { await NotificationService.shared.checkAuthorizationStatus() }
                }
        }
        .modelContainer(sharedModelContainer)
    }
}
