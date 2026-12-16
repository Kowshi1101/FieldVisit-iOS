import Foundation
import Observation

@MainActor @Observable
final class SyncService {
    let repository: VisitRepository
    private let api: any VisitAPI
    private var monitor: NetworkMonitor?
    private(set) var online = false
    private(set) var uploading: Set<UUID> = []
    var error: String?

    init(repository: VisitRepository, api: any VisitAPI) {
        self.repository = repository
        self.api = api
    }

    func start() {
        guard monitor == nil else { return }
        #if DEBUG
        if ProcessInfo.processInfo.environment["VISIT_TEST_RUN"] != nil {
            connectivityChanged(true)
            return
        }
        #endif
        monitor = NetworkMonitor { [weak self] connected in
            self?.connectivityChanged(connected)
        }
    }

    func connectivityChanged(_ connected: Bool) {
        guard online != connected else { return }
        online = connected
        if connected { retryAll() }
    }

    func retryAll() {
        guard online else { return }
        do {
            for visit in try repository.outstanding() { retry(visit) }
        } catch {
            self.error = "Couldn’t load pending visits. Try again."
        }
    }

    func retry(_ visit: Visit) {
        guard online, visit.status != .synced, uploading.insert(visit.id).inserted else { return }
        Task {
            defer { uploading.remove(visit.id) }
            let status: SyncStatus
            do {
                try await api.upload(VisitPayload(visit))
                status = .synced
            } catch {
                status = .failed
            }
            do {
                try repository.update(visit, status: status)
            } catch {
                self.error = "Couldn’t save sync status. Retry to confirm delivery."
            }
        }
    }
}
