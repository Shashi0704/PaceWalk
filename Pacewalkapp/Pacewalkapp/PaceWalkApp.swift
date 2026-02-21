import SwiftUI
import SwiftData

@main
struct PaceWalkApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [WalkSession.self, SavedLocation.self, UserProfile.self])
    }
}
