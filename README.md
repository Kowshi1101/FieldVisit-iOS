# FieldVisit

## Project overview

FieldVisit helps field agents record shop visits when mobile coverage is unreliable. Agents can log a visit, review today’s visits and see which records still need to sync. Each visit is saved on the iPhone before any upload begins, so a failed upload leaves the record available after a restart.

**The backend is a local mock.** A synced visit has been accepted by the mock on this device. No data leaves the device.

## Technology stack

- **iOS 17.0 or later**, Swift and SwiftUI with a lightweight MVVM structure.
- **SwiftData** for persistence, **Observation** for state changes, **Network** for connectivity and **Foundation** for UUIDs, dates and JSON files.
- **XCTest** and Xcode UI automation for testing. No third-party packages, API keys or server setup are required.

## Setup and installation

Use a Mac with Xcode and an iOS 17 or newer simulator runtime or compatible iPhone. The project was verified with Xcode 27.1 and an iPhone 17 Pro simulator running iOS 26.4.

1. Open `FieldVisit.xcodeproj` and select the **FieldVisit** scheme.
2. **Simulator:** Select an installed iPhone simulator as the run destination. No signing account is required.
   **Physical device:** Connect and trust the iPhone, enable Developer Mode and select it as the destination. In the FieldVisit target’s **Signing & Capabilities**, select your development team and use a unique bundle identifier if required.
3. If the Run executable is unset, choose **Product → Scheme → Edit Scheme → Run → Info → Executable** and select **FieldVisit.app**.
4. Press **⌘B** to build or **⌘R** to build and run.

For a single terminal command, start exactly one iPhone simulator, then run this from the repository root. It builds the Debug app, installs it and launches it.

```sh
(
  set -e
  derived="$(mktemp -d)"
  xcodebuild -project FieldVisit.xcodeproj -scheme FieldVisit -configuration Debug \
    -destination 'generic/platform=iOS Simulator' -derivedDataPath "$derived" build
  xcrun simctl install booted "$derived/Build/Products/Debug-iphonesimulator/FieldVisit.app"
  xcrun simctl launch booted local.kowshi.FieldVisit
)
```

## How to use the app

**Today’s visits** lists visits for the device’s current calendar day, newest first. Tap **Log visit**, enter a shop name, choose an outcome, add an optional note and tap **Save**. The form closes after the local save succeeds. Validation and save errors keep the draft open.

| Outcome | When to use it |
| --- | --- |
| Successful | The visit achieved its purpose. |
| Follow-up required | The shop needs another contact or visit. |
| Unavailable | The shop was closed or the contact was unavailable. |

The outcome describes the shop visit. The status below it describes data delivery.

| Status | Meaning |
| --- | --- |
| Pending | Saved locally and waiting for an upload attempt. |
| Syncing | An upload is in progress. This indicator is temporary. |
| Synced | The mock accepted the visit. |
| Failed | The upload failed. The saved visit is available for retry. |

## Architecture and design decisions

```mermaid
flowchart LR
    Form[LogVisitView] --> Draft[LogVisitViewModel]
    Draft -->|Save via injected closure| Repo[VisitRepository]
    Repo --> Store[(SwiftData)]
    Store -->|Query| List[TodayVisitsView]
    List -->|Filter by day| Today[TodayVisitsViewModel]
    Form -->|After save| Sync[SyncService]
    List -->|Retry| Sync
    Monitor[NetworkMonitor] --> Sync
    Sync -->|Fetch outstanding visits and save status| Repo
    Sync -->|VisitAPI| Mock[MockVisitAPI]
```

- **Views and view models** separate presentation from form validation and date filtering. The list observes SwiftData directly with `@Query`, so saved changes appear without a separate refresh.
- **VisitRepository** commits inserts and status updates explicitly and rolls back failed writes. The stored visits also serve as the retry queue, avoiding a second copy of pending work.
- **SyncService** coordinates uploads independently of the form. The `VisitAPI` protocol lets tests substitute a controlled response and leaves room for a real client.

## Offline and sync strategy

A new visit starts as **Pending**. If the device has a network path, the app immediately attempts an upload. Success changes the stored status to **Synced** and an upload error changes it to **Failed**. Offline visits remain pending until connectivity returns.

The app retries pending and failed visits **across all dates** when the network monitor first reports a connection at launch, when the app becomes active while online, or when `NWPathMonitor` reports a transition back online. While connected, tap **Retry** on a row or open **Sync options** (the ellipsis menu) and select **Retry all unsynced visits**.

Each visit has a unique UUID. The sync service skips synced visits and prevents concurrent uploads for the same UUID. After a short delay, the mock writes one JSON file per UUID under `Application Support/MockServer`. Replaying an accepted UUID succeeds without overwriting the original file, even after relaunch. Logging the same shop twice creates two distinct visits.

## Manual testing instructions

Use a Debug build. Start online with **Sync options → Simulate sync failure** off. For offline checks, use an iPhone with cellular data and Wi-Fi disabled, or disconnect the simulator’s Mac from all networks. Wait for the offline banner. The failure toggle simulates an upload error while connected.

| Scenario | Steps | Expected result |
| --- | --- | --- |
| Online save | Log a visit with a distinct shop name and a note. | The new row appears first and becomes **Synced**. |
| Offline save | Disconnect, wait for the banner and save another visit. | The visit appears as **Pending**. Retry controls are disabled. |
| Persistence | While still offline, close the app from the app switcher and reopen it the same day. | The visit, outcome and note remain visible with **Pending** status. |
| Reconnection | Restore connectivity with the app open. | The banner disappears and the pending visit becomes **Synced** without a tap. |
| Upload failure | While online, enable **Simulate sync failure** and save a new visit. | The visit remains visible as **Failed** with a **Retry** button. |
| Individual retry | Disable simulated failure, then tap **Retry** on the failed row. | That row becomes **Synced**. Turning off the toggle alone does not start a retry. |
| Bulk retry | Enable failure, log two visits, wait for both to fail, disable failure and select **Retry all unsynced visits**. | Both rows become **Synced**. |
| Duplicate prevention | Repeat bulk retry several times for the same records and reopen the app. | The row count stays unchanged. The automated replay test separately checks the mock’s file count and contents. |
| Validation | Enter a note and a spaces-only name, choose an outcome and save. Then enter a valid name, reset the picker to **Choose an outcome** and save again. | Both attempts show an error, preserve the draft and create no visit. Select an outcome and save to create one row. |

## Automated testing

Select the **FieldVisit** scheme and an iPhone simulator, then press **⌘U** in Xcode. Review results in the Test navigator (**⌘6**).

The verified simulator run passed all five tests.

- **Four unit tests** in `SyncServiceTests` cover offline queuing, reconnection and overlapping retries, UUID replay across mock instances, draft retention after validation and save failures, and reopening a store with visits from different days.
- **One UI test** in `VisitFlowTests` logs a visit, observes a simulated failure, relaunches the app and retries successfully. It uses an isolated SwiftData store and simulated connectivity. Actual network transitions are a manual check.

## Assumptions and trade-offs

The local mock exercises delivery and retry behavior without a server. A network path does not guarantee internet access, and the mock provides no remote backup or cross-device sync. The list filters records in memory and shows only today’s visits. Retries depend on app activity, connectivity changes or user action. There is no scheduled background worker.

## Future improvements

I would first integrate a real backend that accepts the visit UUID as an idempotency key. Next steps would include editing visits with versioned updates, bounded retries with exponential backoff, background sync when iOS permits it, and tests for interrupted uploads, date changes and real connectivity transitions.
