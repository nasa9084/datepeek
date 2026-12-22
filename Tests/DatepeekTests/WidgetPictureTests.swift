import XCTest
import SwiftUI
@testable import Datepeek

/// Draws the small widget at several text sizes so that cut off text can be seen in CI's
/// widget-pictures artifact.
@MainActor
final class WidgetPictureTests: XCTestCase {
    private let sizes: [DynamicTypeSize] = [.large, .xxLarge, .xxxLarge, .accessibility3]

    func testDrawSmallWidget() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        // A Wednesday in December: the longest texts in English
        let date = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 23, hour: 12)))
        for language in ["ja_JP", "en_US"] {
            let info = DayInfo(date: date, locale: Locale(identifier: language))
            try save(grid { SmallDateView(info: info) }, as: "small-\(language)")
        }
    }

    /// The content area of the small widget (less 16 pt margins) on a small and a large iPhone
    private func grid(@ViewBuilder _ content: @escaping () -> some View) -> some View {
        VStack(spacing: 16) {
            ForEach([CGFloat(109), 125, 138], id: \.self) { side in
                HStack(spacing: 16) {
                    ForEach(self.sizes, id: \.self) { size in
                        content()
                            .frame(width: side, height: side)
                            .padding(16)
                            .background(Color(white: 0.94), in: RoundedRectangle(cornerRadius: 24))
                            .environment(\.dynamicTypeSize, size)
                    }
                }
            }
        }
        .padding(16)
        .background(.white)
        .environment(\.colorScheme, .light)
    }

    private func save(_ view: some View, as name: String) throws {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        let png = try XCTUnwrap(renderer.uiImage?.pngData())
        guard let folder = ProcessInfo.processInfo.environment["PICTURE_DIR"] else { return }
        try png.write(to: URL(fileURLWithPath: folder).appendingPathComponent("\(name).png"))
    }
}
