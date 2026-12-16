import SwiftData

@MainActor
final class VisitRepository {
    private let context: ModelContext

    init(_ context: ModelContext) {
        self.context = context
        context.autosaveEnabled = false
    }

    func insert(_ visit: Visit) throws {
        context.insert(visit)
        try commit()
    }

    func update(_ visit: Visit, status: SyncStatus) throws {
        visit.status = status
        try commit()
    }

    private func commit() throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    func outstanding() throws -> [Visit] {
        try context.fetch(FetchDescriptor<Visit>()).filter { $0.status != .synced }
    }
}
