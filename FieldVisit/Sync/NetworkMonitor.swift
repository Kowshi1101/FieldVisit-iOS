import Network

final class NetworkMonitor {
    private let monitor = NWPathMonitor()

    init(onChange: @escaping @MainActor @Sendable (Bool) -> Void) {
        monitor.pathUpdateHandler = { path in
            let online = path.status == .satisfied
            Task { @MainActor in onChange(online) }
        }
        monitor.start(queue: DispatchQueue(label: "FieldVisit.connectivity"))
    }

    deinit { monitor.cancel() }
}
