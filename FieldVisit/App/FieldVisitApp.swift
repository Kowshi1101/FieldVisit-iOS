import SwiftUI
import SwiftData

@main
@MainActor
struct FieldVisitApp: App {
    private let container: ModelContainer?
    private let sync: SyncService?
    @Environment(\.scenePhase) private var phase

    init() {
        var config = ModelConfiguration()
        #if DEBUG
        if let run = ProcessInfo.processInfo.environment["VISIT_TEST_RUN"] {
            config = ModelConfiguration(url: URL.temporaryDirectory.appending(path: run + ".store"))
            UserDefaults.standard.register(defaults: [MockVisitAPI.failureKey: true])
        }
        #endif
        let store = try? ModelContainer(for: Visit.self, configurations: config)
        container = store
        sync = store.map {
            SyncService(repository: VisitRepository($0.mainContext), api: MockVisitAPI())
        }
    }

    var body: some Scene {
        WindowGroup {
            if let container, let sync {
                TodayVisitsView(sync: sync)
                    .modelContainer(container)
                    .tint(.teal)
                    .onAppear { sync.start() }
                    .onChange(of: phase) {
                        if phase == .active { sync.retryAll() }
                    }
            } else {
                ContentUnavailableView("Storage unavailable", systemImage: "externaldrive.badge.exclamationmark",
                                       description: Text("Check free space and reopen FieldVisit."))
            }
        }
    }
}
