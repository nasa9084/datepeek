import SwiftUI
import WidgetKit

/// The widget's content. It is also in the app so that the tests can draw it.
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
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .frame(maxWidth: .infinity, alignment: .leading)
        default:
            SmallDateView(info: info)
        }
    }
}

/// The small Home Screen widget: weekday, day, then year and month.
///
/// The widget does not grow with the text size setting, so the day gives way first: the lines above
/// and below it are laid out before it, and shrink rather than get cut off.
struct SmallDateView: View {
    let info: DayInfo

    var body: some View {
        VStack(spacing: 2) {
            Text(info.weekdayText)
                .font(.custom("LINESeedJP-Bold", size: 17, relativeTo: .headline))
                .foregroundStyle(.secondary)
                .layoutPriority(1)
            Text(verbatim: "\(info.day)")
                .font(.custom("LINESeedJP-Bold", size: 56, relativeTo: .largeTitle))
            Text(info.monthText)
                .font(.custom("LINESeedJP-Bold", size: 13, relativeTo: .caption))
                .foregroundStyle(.secondary)
                .layoutPriority(1)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.4)
        // Leave room in the widget for the day at the largest text sizes
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
