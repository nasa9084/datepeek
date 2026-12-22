import AppIntents

/// What a tap on the control or the widget does: nothing but bring the date up to date.
///
/// There is nothing to do in the app, so a tap must not open it. The system reloads a control or
/// a widget after its intent has run, which is all the work there is.
struct RefreshDateIntent: AppIntent {
    static let title: LocalizedStringResource = "日付を新しくする"
    static let openAppWhenRun = false
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult {
        .result()
    }
}
