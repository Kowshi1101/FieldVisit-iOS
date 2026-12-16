import SwiftUI

struct VisitRowView: View {
    let visit: Visit
    let sync: SyncService

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(visit.shop).font(.headline)
                Spacer()
                Text(visit.date, style: .time).foregroundStyle(.secondary)
            }
            Text(visit.outcome.rawValue).font(.subheadline)
            if !visit.note.isEmpty { Text(visit.note).foregroundStyle(.secondary) }
            HStack {
                if sync.uploading.contains(visit.id) {
                    Label("Syncing", systemImage: "arrow.triangle.2.circlepath")
                } else if visit.status == .synced {
                    Label("Synced", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                } else {
                    Label(visit.status.rawValue, systemImage: visit.status == .failed ? "exclamationmark.circle" : "clock")
                        .foregroundStyle(visit.status == .failed ? Color.red : Color.secondary)
                    Spacer()
                    Button("Retry") { sync.retry(visit) }.buttonStyle(.borderless).disabled(!sync.online)
                }
            }.font(.subheadline)
        }.padding(.vertical, 6)
    }
}
