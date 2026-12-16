import Foundation

struct VisitPayload: Codable, Sendable {
    let id: UUID
    let shop: String
    let outcome: VisitOutcome
    let note: String
    let date: Date

    init(_ visit: Visit) {
        id = visit.id
        shop = visit.shop
        outcome = visit.outcome
        note = visit.note
        date = visit.date
    }
}

protocol VisitAPI: Sendable {
    func upload(_ payload: VisitPayload) async throws
}
