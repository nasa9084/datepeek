import SwiftUI

struct ContentView: View {
    /// Runs `UpdateDateIntent` at 0:00 every day. Shared from the Shortcuts app; the automation in it is
    /// off until the person who adds it turns it on
    private static let midnightShortcut = URL(string: "https://www.icloud.com/shortcuts/075978d212384d6bbabc64699f9c5716")!
    /// The list of automations in the Shortcuts app, with a switch for each. Not in Apple's documentation;
    /// it works on iOS 27, and the scheme alone still opens the app
    private static let automations = URL(string: "shortcuts://automations")!

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TimelineView(.everyMinute) { context in
                        TodayView(info: DayInfo(date: context.date))
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                }

                Section("コントロールセンターに追加する") {
                    Step(number: 1, text: "画面の右上から下へスワイプして、コントロールセンターを開きます。")
                    Step(number: 2, text: "左上の＋をタップし、「コントロールを追加」をタップします。")
                    Step(number: 3, text: "「Datepeek」を探して「今日の日付」をタップします。")
                    Step(number: 4, text: "右下の角をドラッグすると、大きくして文字でも日付と曜日を出せます。")
                }

                Section {
                    Text("ロック画面の下のボタンや、アクションボタンにも同じように追加できます。日付が変わってすぐは前の日付のまま見えることがあります。その場合は一度タップすると新しくなります。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section {
                    // Before iOS 27 a shared shortcut cannot carry its automation
                    if #available(iOS 27.0, *) {
                        Step(number: 1, text: "毎日0時に日付を新しくするショートカットを追加します。")
                        Link(destination: Self.midnightShortcut) {
                            Label("ショートカットを追加", systemImage: "plus.square.on.square")
                        }
                        Step(number: 2, text: "ショートカットを追加したら、オートメーションの一覧で「Datepeek」のスイッチをオンにします。")
                        Link(destination: Self.automations) {
                            Label("オートメーションの一覧を開く", systemImage: "switch.2")
                        }
                    } else {
                        Text("ショートカットアプリのオートメーションで、毎日0時に「日付を新しくする」（Datepeek）を実行します。確認なしの実行と、画面ロック中の実行も許可しておきます。")
                    }
                } header: {
                    Text("0時に日付を書き換える")
                } footer: {
                    Text("日付をいつ書き換えるかはiOSが決めるため、何もしないと朝まで前の日付が残ることがあります。")
                }
            }
            .navigationTitle(Text(verbatim: "Datepeek"))
        }
    }
}

private struct TodayView: View {
    let info: DayInfo

    var body: some View {
        VStack(spacing: 4) {
            Text(info.weekdayText)
                .font(.custom("LINESeedJP-Bold", size: 22, relativeTo: .title2))
                .foregroundStyle(.secondary)
            Text(verbatim: "\(info.day)")
                .font(.custom("LINESeedJP-Bold", size: 96, relativeTo: .largeTitle))
            Text(info.monthText)
                .font(.custom("LINESeedJP-Bold", size: 17, relativeTo: .headline))
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 24)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(info.date.formatted(date: .complete, time: .omitted))
    }
}

private struct Step: View {
    let number: Int
    let text: LocalizedStringKey

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(verbatim: "\(number)")
                .font(.headline)
                .foregroundStyle(.tint)
            Text(text)
        }
    }
}

#Preview {
    ContentView()
}
