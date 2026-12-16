import Foundation

actor MockVisitAPI: VisitAPI {
    static let failureKey = ProcessInfo.processInfo.environment["VISIT_TEST_RUN"].map { "failure-" + $0 } ?? "simulateFailure"
    private let directory: URL

    init(directory: URL = URL.applicationSupportDirectory.appending(path: "MockServer")) {
        self.directory = directory
    }

    func upload(_ payload: VisitPayload) async throws {
        try await Task.sleep(for: .milliseconds(300))
        let destination = directory.appending(path: payload.id.uuidString + ".json")
        // Replaying an accepted request succeeds without replacing the original.
        if FileManager.default.fileExists(atPath: destination.path) { return }
        #if DEBUG
        if directory == URL.applicationSupportDirectory.appending(path: "MockServer"),
           UserDefaults.standard.bool(forKey: Self.failureKey) {
            throw URLError(.cannotConnectToHost)
        }
        #endif
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(payload).write(to: destination, options: .atomic)
    }
}
