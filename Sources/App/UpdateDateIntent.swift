import AppIntents

/// An action for the Shortcuts app that brings the control and the widget up to date.
///
/// The system picks the time of every other update, which can be hours after midnight. An automation
/// in Shortcuts that runs this at 0:00 every day does not wait for that. It is in the app and not in
/// the extension so that the app is what asks for the reload, as `ControlCenter` expects.
struct UpdateDateIntent: AppIntent {
    static let title: LocalizedStringResource = "日付を新しくする"
    static let description = IntentDescription("コントロールとウィジェットの日付を今日に書き換えます。毎日0時に実行するオートメーションで使います。")
    static let openAppWhenRun = false
    // The date is no secret, and at midnight the iPhone is usually locked
    static let authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    func perform() async throws -> some IntentResult {
        DatepeekApp.reload()
        return .result()
    }
}
