import SwiftUI

struct WeeklyView: View {
    @Bindable var model: Reminders
    let demoDate: Date?
    @Environment(\.colorScheme) private var scheme
    @State private var preview = Preview()
    @State private var confirming = false
    private var gold: Color { scheme == .dark ? Color(red: 1, green: 0.8, blue: 0.45) : Color(red: 0.51, green: 0.30, blue: 0.05) }

    private func label(_ date: Date, day: Bool = false) -> String {
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US")
        format.timeZone = Source.zone
        format.dateFormat = day ? "EEEE, MMMM d" : "h:mm a"
        return format.string(from: date)
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let now = demoDate ?? context.date
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Shabbos Timer").font(.largeTitle.bold())
                            Text("Highland Park, Illinois").foregroundStyle(.secondary)
                        }
                        Spacer()
                        HStack(spacing: 5) {
                            ForEach(0..<2) { _ in
                                VStack(spacing: 2) {
                                    Image(systemName: "flame.fill").font(.caption)
                                    RoundedRectangle(cornerRadius: 2).frame(width: 7, height: 24)
                                    Capsule().frame(width: 15, height: 3)
                                }
                            }
                        }.foregroundStyle(gold).accessibilityHidden(true)
                    }
                    if demoDate != nil { Text("Sample schedule").foregroundStyle(gold) }
                    if model.stale {
                        Text(model.weeks.isEmpty ? "Couldn’t verify times with Chabad. No new alarms were set." : "Showing saved times. Chabad didn’t return an updated schedule.")
                        Link("Open Highland Park calendar", destination: Reminders.site)
                        if demoDate == nil {
                            HStack {
                                PasteButton(payloadType: String.self) { items in
                                    if let text = items.first { Task { await model.refresh(page: text) } }
                                }
                                Text("Paste calendar text from Chabad").font(.footnote)
                            }
                        }
                    }
                    if let text = model.message { Text(text) }
                    if model.refreshFailed { Text("Background refresh unavailable. Check Settings.") }
                    let active = model.weeks.filter { $0.completeAt > now }
                    if let next = active.flatMap(\.times).first(where: { $0 > now }) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Next reminder").font(.headline)
                            Text(label(next, day: true) + " · " + label(next))
                                .font(.title3.bold()).foregroundStyle(gold)
                            if let end = model.coveredThrough(now: now) {
                                Text("Scheduled through " + label(end, day: true)).font(.subheadline)
                            }
                        }
                    }
                    if active.count == 1 { Text("Waiting for next week’s times.") }
                    ForEach(Array(active.enumerated()), id: \.element.candles) { index, week in
                        Text(index == 0 ? "This week" : "Next week")
                            .font(.title2.bold()).accessibilityAddTraits(.isHeader)
                        VStack(alignment: .leading, spacing: 16) {
                            row(week, 0, now)
                            Divider()
                            row(week, 1, now)
                        }
                        .padding(18)
                        .background(.background, in: RoundedRectangle(cornerRadius: 22))
                    }
                    if model.busy { ProgressView("Checking times…") }
                    if demoDate == nil {
                        Button(model.enabled ? "Turn off alarms" : "Enable alarms") {
                            if model.enabled { Task { await model.toggle() } }
                            else { confirming = true }
                        }
                        .disabled(model.busy || (!model.enabled && active.isEmpty))
                        .buttonStyle(.borderedProminent)
                    }
                    Button {
                        if preview.isPlaying { preview.stop() }
                        else {
                            do { try preview.play() } catch { model.message = "Sound preview unavailable." }
                        }
                    } label: {
                        Label(preview.isPlaying ? "Stop Sound" : "Test Sound",
                              systemImage: preview.isPlaying ? "stop.fill" : "play.fill")
                    }.buttonStyle(.bordered).controlSize(.large)
                    Text("Shalom Aleichem · Piano by leberch")
                    Text("Highland Park local time\nShabbat times provided by Chabad.org/ShabbatTimes")
                        .font(.footnote).foregroundStyle(.secondary)
                }.padding(22).frame(maxWidth: 620, alignment: .leading)
            }
            .refreshable { if demoDate == nil { await model.refresh() } }
            .background(scheme == .dark ? Color(white: 0.07) : Color(red: 0.98, green: 0.965, blue: 0.93))
            .tint(gold)
        }
        .alert("Test alarms on this phone?", isPresented: $confirming) {
            Button("Enable") { Task { await model.toggle() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The piano clip lasts 30 seconds. The system alarm may repeat until stopped, even in Silent mode or Focus.")
        }
        .task(id: model.weeks.first?.completeAt) {
            guard demoDate == nil, let end = model.weeks.first?.completeAt else { return }
            do {
                try await Task.sleep(for: .seconds(max(0, end.timeIntervalSinceNow)))
                await model.refresh()
            } catch { return }
        }
        .onDisappear { preview.stop() }
    }

    private func row(_ week: Week, _ index: Int, _ now: Date) -> some View {
        let instant = week.times[index]
        let scheduled = model.confirmed[week.id(for: index)] == instant
        let status = instant <= now ? "Past" : !model.enabled ? "Off" : scheduled ? "Scheduled" : "Needs attention"
        return VStack(alignment: .leading, spacing: 6) {
            Text(label(instant, day: true)).font(.headline)
            Text("Reminder · " + label(instant)).font(.title3.bold()).foregroundStyle(gold)
            if index == 0 {
                Text("Candle lighting · " + label(week.candles))
            } else if week.finalEnd != week.shabbatEnd {
                Text("Shabbos ends Saturday at " + label(week.shabbatEnd))
                Text("Reminder delayed until Yom Tov ends at " + label(week.finalEnd))
            } else {
                Text("Shabbos ends · " + label(week.shabbatEnd))
            }
            Label(status, systemImage: status == "Scheduled" ? "checkmark.circle.fill" : "bell")
                .font(.subheadline).foregroundStyle(.secondary)
        }
    }
}
