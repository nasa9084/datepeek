import BackgroundTasks
import SwiftUI
import WidgetKit

@main
struct DatepeekApp: App {
    /// Also in BGTaskSchedulerPermittedIdentifiers (project.yml)
    private nonisolated static let refreshTask = "tech.web-apps.datepeek.refresh"

    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                // Opening the app is a chance to bring the control and the widget up to date
                Self.reload()
            case .background:
                Self.scheduleRefresh()
            default:
                break
            }
        }
        // Updates the control after midnight when no widget is placed to do it. The system picks the time
        .backgroundTask(.appRefresh(Self.refreshTask)) {
            Self.scheduleRefresh()
            Self.reload()
        }
    }

    /// Asks the system to reload the control and the widget. Also what the Shortcuts action does
    nonisolated static func reload() {
        ControlCenter.shared.reloadControls(ofKind: "tech.web-apps.datepeek.date")
        WidgetCenter.shared.reloadAllTimelines()
    }

    private nonisolated static func scheduleRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: refreshTask)
        request.earliestBeginDate = DayInfo.nextMidnight()
        // Fails where background refresh is turned off or not available, such as on the simulator
        try? BGTaskScheduler.shared.submit(request)
    }
}
