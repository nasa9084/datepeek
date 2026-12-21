import SwiftUI
import WidgetKit

@main
struct DatepeekApp: App {
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .onChange(of: scenePhase) { _, phase in
            // Opening the app is a chance to bring the control and the widget up to date
            if phase == .active {
                ControlCenter.shared.reloadControls(ofKind: "tech.web-apps.datepeek.date")
                WidgetCenter.shared.reloadAllTimelines()
            }
        }
    }
}
