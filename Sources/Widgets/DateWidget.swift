import SwiftUI
import WidgetKit

/// A Home and Lock Screen widget with today's date.
///
/// Controls have no timeline: the system reloads them when they are used or when the app asks.
/// This widget's timeline does end at midnight, so when the system asks for the next one it also
/// asks Control Center to reload the control (only while this widget is placed somewhere).
struct DateWidget: Widget {
    static let kind = "tech.web-apps.datepeek.date-widget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: Provider()) { entry in
            DateWidgetView(info: DayInfo(date: entry.date))
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("今日の日付")
        .description("今日の日付と曜日を表示します。")
        .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular, .accessoryInline])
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
            let tomorrowMidnight = DayInfo.nextMidnight(after: midnight)
            completion(Timeline(
                entries: [Entry(date: now), Entry(date: midnight)],
                policy: .after(tomorrowMidnight)
            ))
        }
    }
}

struct DateWidgetView: View {
    let info: DayInfo
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .accessoryInline:
            Text(verbatim: "\(info.dateText) \(info.weekdayText)")
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                Image(info.symbolName)
                    .font(.system(size: 22))
            }
        case .accessoryRectangular:
            VStack(alignment: .leading) {
                Text(info.dateText)
                    .font(.custom("LINESeedJP-Bold", size: 22, relativeTo: .title))
                Text(info.weekdayText)
                    .font(.custom("LINESeedJP-Bold", size: 15, relativeTo: .body))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        default:
            VStack(spacing: 2) {
                Text(info.weekdayText)
                    .font(.custom("LINESeedJP-Bold", size: 17, relativeTo: .headline))
                    .foregroundStyle(.secondary)
                Text(verbatim: "\(info.day)")
                    .font(.custom("LINESeedJP-Bold", size: 56, relativeTo: .largeTitle))
                    .minimumScaleFactor(0.5)
                Text(info.date.formatted(.dateTime.year().month(.wide)))
                    .font(.custom("LINESeedJP-Bold", size: 13, relativeTo: .caption))
                    .foregroundStyle(.secondary)
            }
        }
    }
}
