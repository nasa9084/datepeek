import AppIntents
import SwiftUI
import WidgetKit

/// A Home and Lock Screen widget with today's date.
///
/// Controls have no timeline: the system reloads them when they are used or when the app asks.
/// This widget's timeline does end at midnight, so when the system asks for the next one it also
/// asks Control Center to reload the control (only while this widget is placed somewhere).
/// Nothing runs when the widget moves on to its next entry, so the timeline has to end there: the
/// midnight entry is only what shows until the system asks.
struct DateWidget: Widget {
    static let kind = "tech.web-apps.datepeek.date-widget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: Provider()) { entry in
            TappableDateWidgetView(info: DayInfo(date: entry.date))
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("今日の日付")
        .description("今日の日付と曜日を表示します。")
        .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular, .accessoryInline])
        // The margins are added inside the button instead
        .contentMarginsDisabled()
    }

    struct Entry: TimelineEntry {
        let date: Date
    }

    struct Provider: TimelineProvider {
        func placeholder(in context: Context) -> Entry {
            Entry(date: .now)
        }

        func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
            completion(Entry(date: .now))
        }

        func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
            ControlCenter.shared.reloadControls(ofKind: DateControl.kind)
            let now = Date.now
            let midnight = DayInfo.nextMidnight(after: now)
            completion(Timeline(
                entries: [Entry(date: now), Entry(date: midnight)],
                policy: .after(DayInfo.nextRefresh(after: now))
            ))
        }
    }
}

/// The widget as one button, margins included: a tap anywhere else on a widget opens the app.
/// (The inline widget above the clock cannot have a button, so it still does.)
private struct TappableDateWidgetView: View {
    let info: DayInfo
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetContentMargins) private var margins

    var body: some View {
        if family == .accessoryInline {
            DateWidgetView(info: info)
        } else {
            Button(intent: RefreshDateIntent()) {
                DateWidgetView(info: info)
                    .padding(margins)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
            }
            .buttonStyle(StillButtonStyle())
        }
    }
}

/// Shows no reaction to being pressed
private struct StillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
    }
}
