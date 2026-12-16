import Foundation
import Observation

@MainActor @Observable
final class LogVisitViewModel {
    var shop = ""
    var outcome: VisitOutcome?
    var note = ""
    var error: String?
    private(set) var saving = false

    func save(insert: (Visit) throws -> Void) -> Visit? {
        guard !saving else { return nil }
        let name = shop.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, let outcome else {
            error = "Enter a shop name and choose an outcome."
            return nil
        }
        saving = true
        let visit = Visit(shop: name, outcome: outcome, note: note)
        do {
            try insert(visit)
            return visit
        } catch {
            saving = false
            self.error = "Couldn’t save on this device. Check free space and try again."
            return nil
        }
    }
}
