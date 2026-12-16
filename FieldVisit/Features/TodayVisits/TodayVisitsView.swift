import SwiftUI
import SwiftData

struct TodayVisitsView: View {
    let sync: SyncService
    @Query(sort: \Visit.date, order: .reverse) private var visits: [Visit]
    @State private var logging = false
    #if DEBUG
    @AppStorage(MockVisitAPI.failureKey) private var simulateFailure = false
    #endif

    var body: some View {
        NavigationStack {
            TimelineView(.everyMinute) { timeline in
                let today = TodayVisitsViewModel.today(visits, at: timeline.date)
                List {
                    if !sync.online {
                        Label("Offline · Visits saved on device", systemImage: "wifi.slash")
                    }
                    if let error = sync.error {
                        Button(error) {
                            sync.error = nil
                            sync.retryAll()
                        }
                    }
                    Section(timeline.date.formatted(date: .long, time: .omitted)) {
                        if today.isEmpty {
                            ContentUnavailableView("No visits yet", systemImage: "storefront",
                                description: Text("Log your first shop visit for today."))
                        }
                        ForEach(today) { VisitRowView(visit: $0, sync: sync) }
                    }
                }
            }
            .navigationTitle("Today’s visits")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button("Retry all unsynced visits") { sync.retryAll() }.disabled(!sync.online)
                        #if DEBUG
                        Toggle("Simulate sync failure", isOn: $simulateFailure)
                        #endif
                    } label: { Label("Sync options", systemImage: "ellipsis.circle") }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button { logging = true } label: {
                    Label("Log visit", systemImage: "plus").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent).controlSize(.large).padding()
            }
            .sheet(isPresented: $logging) { LogVisitView(sync: sync) }
        }
    }
}
