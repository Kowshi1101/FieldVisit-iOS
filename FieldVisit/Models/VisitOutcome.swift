enum VisitOutcome: String, CaseIterable, Codable {
    case successful = "Successful"
    case followUp = "Follow-up required"
    case unavailable = "Unavailable"
}
