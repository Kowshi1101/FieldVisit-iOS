import XCTest
import SwiftData
@testable import FieldVisit

private actor StubAPI: VisitAPI {
    var requests: [UUID] = []

    func upload(_ payload: VisitPayload) async throws {
        requests.append(payload.id)
        if requests.count == 1 { throw URLError(.timedOut) }
    }
}

final class SyncServiceTests: XCTestCase {
    @MainActor
    private func waitForUploads(_ service: SyncService) async throws {
        for _ in 0..<100 {
            if service.uploading.isEmpty { return }
            try await Task.sleep(for: .milliseconds(20))
        }
        XCTFail("Uploads did not finish")
    }

    @MainActor
    func testOfflineThenReconnectAndManualRetry() async throws {
        let store = try ModelContainer(for: Visit.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let repo = VisitRepository(store.mainContext)
        let api = StubAPI()
        let service = SyncService(repository: repo, api: api)
        let visit = Visit(shop: "Market", outcome: .successful, note: "", date: .distantPast)
        try repo.insert(visit)
        service.retry(visit)
        XCTAssertEqual(visit.status, .pending)
        XCTAssertTrue(service.uploading.isEmpty)
        service.connectivityChanged(true)
        service.retryAll()
        try await waitForUploads(service)
        XCTAssertEqual(visit.status, .failed)
        service.retry(visit)
        service.retry(visit)
        try await waitForUploads(service)
        XCTAssertEqual(visit.status, .synced)
        let requests = await api.requests
        XCTAssertEqual(requests, [visit.id, visit.id])
        XCTAssertTrue(try repo.outstanding().isEmpty)
    }

    @MainActor
    func testReplayPreservesFirstUploadAcrossAPIInstances() async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let visit = Visit(shop: "Market", outcome: .successful, note: "Original")
        try await MockVisitAPI(directory: directory).upload(VisitPayload(visit))
        visit.note = "Replay"
        try await MockVisitAPI(directory: directory).upload(VisitPayload(visit))
        let files = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        XCTAssertEqual(files.count, 1)
        let data = try Data(contentsOf: XCTUnwrap(files.first))
        XCTAssertEqual(try JSONDecoder().decode(VisitPayload.self, from: data).note, "Original")
    }

    @MainActor
    func testDraftSurvivesValidationAndSaveError() async throws {
        let form = LogVisitViewModel()
        form.note = "Back tomorrow"
        form.shop = "Market"
        XCTAssertNil(form.save { _ in XCTFail() })
        form.outcome = .followUp
        XCTAssertNil(form.save { _ in throw CocoaError(.fileWriteOutOfSpace) })
        XCTAssertFalse(form.saving)
        let saved = try XCTUnwrap(form.save { _ in })
        XCTAssertEqual(saved.note, "Back tomorrow")
        XCTAssertEqual(saved.shop, "Market")
        XCTAssertEqual(saved.outcome, .followUp)
        XCTAssertNil(form.save { _ in XCTFail() })
    }

    @MainActor
    func testReopenStoreAndFilterToday() async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let config = ModelConfiguration(url: directory.appending(path: "test.store"))
        let now = Date()
        do {
            let store = try ModelContainer(for: Visit.self, configurations: config)
            let repo = VisitRepository(store.mainContext)
            try repo.insert(Visit(shop: "Today", outcome: .successful, note: "Saved", date: now))
            try repo.insert(Visit(shop: "Old", outcome: .unavailable, note: "", date: .distantPast))
        }
        let reopened = try ModelContainer(for: Visit.self, configurations: config)
        let records = try VisitRepository(reopened.mainContext).outstanding()
        XCTAssertEqual(records.count, 2)
        XCTAssertEqual(TodayVisitsViewModel.today(records, at: now).map(\.shop), ["Today"])
    }
}
