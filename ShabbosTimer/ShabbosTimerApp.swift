import SwiftUI

@main struct ShabbosTimerApp: App {
    @Environment(\.scenePhase) private var phase
    @State private var model: Reminders
    @State private var requested = false
    private var demoDate: Date?

    init() {
        let url = URL.documentsDirectory.appendingPathComponent("weeks.json")
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-demo") {
            let sample = Reminders(cache: WeekCache(url: url))
            let input = """
            Highland Park, IL 60035
            Friday, April 11, 2025 Light Candles at 7:00 PM
            Saturday, April 12, 2025 Light Holiday Candles after 8:02 PM
            Sunday, April 13, 2025 Light Holiday Candles after 8:04 PM
            Monday, April 14, 2025 Holiday Ends 8:05 PM
            Friday, April 18, 2025 Light Candles at 7:07 PM
            Saturday, April 19, 2025 Shabbat Ends 8:09 PM
            """
            sample.weeks = (try? Source.parse(input)) ?? []
            if let first = sample.weeks.first {
                sample.enabled = true
                sample.confirmed[first.id(for: 0)] = first.times[0]
                demoDate = first.candles.addingTimeInterval(-3600)
            }
            _model = State(initialValue: sample)
            return
        }
        #endif
        _model = State(initialValue: Reminders(cache: WeekCache(url: url), live: true))
    }

    var body: some Scene {
        WindowGroup {
            WeeklyView(model: model, demoDate: demoDate)
                .task(id: phase) {
                    guard phase == .active, demoDate == nil else { return }
                    #if DEBUG
                    if !requested && !model.enabled && ProcessInfo.processInfo.arguments.contains("-enableAlarms") {
                        requested = true
                        Task { await model.toggle() }
                        return
                    }
                    #endif
                    await model.refresh()
                }
        }
        .backgroundTask(.appRefresh(Reminders.taskID)) {
            await model.refresh()
        }
    }
}
