import AppIntents

/// Opens the app. The action of the control: a control has to do something when tapped,
/// and the tap also makes the system reload the control, so the date is fresh again.
/// Built into both the app and the widget extension, as opening the app needs.
struct OpenDatepeekIntent: AppIntent {
    static let title: LocalizedStringResource = "Datepeekを開く"
    static let openAppWhenRun = true
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult {
        .result()
    }
}
