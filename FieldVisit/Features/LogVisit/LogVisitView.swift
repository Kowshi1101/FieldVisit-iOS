import SwiftUI

struct LogVisitView: View {
    let sync: SyncService
    @State private var form = LogVisitViewModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Shop") {
                    TextField("Shop name", text: $form.shop)
                }
                Section("Outcome") {
                    Picker("Outcome", selection: $form.outcome) {
                        ForEach(VisitOutcome.allCases, id: \.self) { outcome in
                            Text(outcome.rawValue).tag(Optional(outcome))
                        }
                        Text("Choose an outcome").tag(nil as VisitOutcome?)
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
                Section("Note") {
                    TextField("Add details (optional)", text: $form.note, axis: .vertical)
                        .lineLimit(3...8)
                }
                if let error = form.error { Text(error).foregroundStyle(.red) }
            }
            .navigationTitle("Log visit")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if let visit = form.save(insert: sync.repository.insert) {
                            dismiss()
                            sync.retry(visit)
                        }
                    }.disabled(form.saving)
                }
            }
        }
    }
}
