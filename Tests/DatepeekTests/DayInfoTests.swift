import XCTest
import UIKit
@testable import Datepeek

final class DayInfoTests: XCTestCase {
    func testEverySymbolIsInTheApp() {
        for language in ["ja", "en"] {
            for weekday in 1...7 {
                for day in 1...31 {
                    let name = DayInfo.symbolName(day: day, weekday: weekday, language: language)
                    // The tests run inside the app, so its asset catalog is the main bundle's
                    XCTAssertNotNil(UIImage(named: name), name)
                }
            }
        }
    }

    func testDayAndWeekday() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Tokyo"))
        // 2026-12-22 is a Tuesday
        let date = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 22, hour: 0, minute: 30)))
        let info = DayInfo(date: date, calendar: calendar)
        XCTAssertEqual(info.day, 22)
        XCTAssertEqual(info.weekday, 3)
    }

    func testNextMidnight() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Tokyo"))
        let date = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 31, hour: 23, minute: 59)))
        let midnight = DayInfo.nextMidnight(after: date, calendar: calendar)
        XCTAssertEqual(calendar.dateComponents([.year, .month, .day, .hour, .minute], from: midnight),
                       DateComponents(year: 2027, month: 1, day: 1, hour: 0, minute: 0))
    }

    func testNextRefresh() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Tokyo"))
        func at(_ day: Int, _ hour: Int, _ minute: Int) throws -> Date {
            try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute)))
        }
        // In an hour, but never past midnight
        XCTAssertEqual(DayInfo.nextRefresh(after: try at(22, 14, 30), calendar: calendar), try at(22, 15, 30))
        XCTAssertEqual(DayInfo.nextRefresh(after: try at(22, 23, 30), calendar: calendar), try at(23, 0, 0))
        XCTAssertEqual(DayInfo.nextRefresh(after: try at(23, 0, 0), calendar: calendar), try at(23, 1, 0))
    }
}
