import Foundation
import SwiftData

@Model
final class Visit {
    @Attribute(.unique) var id: UUID
    var shop: String
    var outcome: VisitOutcome
    var note: String
    var date: Date
    var status: SyncStatus

    init(shop: String, outcome: VisitOutcome, note: String, date: Date = .now) {
        id = UUID()
        self.shop = shop
        self.outcome = outcome
        self.note = note
        self.date = date
        status = .pending
    }
}
