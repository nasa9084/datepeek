import AppIntents
import SwiftUI
import WidgetKit

/// Today's date and weekday in Control Center (and on the Lock Screen or the Action button).
///
/// In the smallest Control Center size only the symbol shows, so the date is drawn into a custom
/// symbol, one for each day and weekday. Larger sizes also show the date and the weekday as text.
struct DateControl: ControlWidget {
    static let kind = "tech.web-apps.datepeek.date"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind, provider: Provider()) { info in
            ControlWidgetButton(action: OpenDatepeekIntent()) {
                Label {
                    Text(info.dateText)
                    Text(info.weekdayText)
                } icon: {
                    Image(info.symbolName)
                }
            }
        }
        .displayName("今日の日付")
        .description("今日の日付と曜日を表示します。")
    }

    struct Provider: ControlValueProvider {
        var previewValue: DayInfo { DayInfo() }

        func currentValue() async throws -> DayInfo {
            DayInfo()
        }
    }
}
