# Shabbos Timer Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal** Give two family iPhones a hands-free weekly reminder matching Chabad’s Highland Park times, including consecutive holidays.

**Architecture** A SwiftUI screen reads a verified weekly schedule and the phone’s confirmed alarms. Pure Swift transforms local calendar events into absolute dates. One coordinator serializes refresh, persistence and reconciliation with AlarmKit.

**Tech Stack** Swift 6, SwiftUI, AlarmKit, AVFoundation, Foundation, BackgroundTasks, XCTest and XCUITest in one iOS app project.

**Spec** [Approved product decisions and technical acceptance criteria](../specs/2026-12-13-shabbos-timer-design.md) and [glossary](../../../GLOSSARY.md).

## Global Constraints

- Target iOS 26 or later.
- Use Highland Park, Illinois 60035 and America/Chicago throughout, including during travel.
- Schedule Friday at Chabad candle lighting minus 10 minutes and the ending reminder at the final applicable end time plus 1 minute.
- Use one 30-second instrumental Shalom Aleichem at moderate volume with automatic stop, including when locked with Silent mode and Focus active.
- Require no routine opening, importing, dismissal, signing renewal or reinstallation by either parent.
- Keep project files, build products under our control and any worktrees inside shabbos-timer.
- No public listing, commercial release, paid services or external submissions without explicit approval.

---

## Execution contract

Use inline execution for one continuous session unless the owner chooses otherwise. Use a local feature branch based on the committed plan, with an ignored worktree under the primary checkout’s `.worktrees/`. Keep build output in that worktree. No pushes or merges. The starting repository contains documents only. No baseline iOS tests exist.

Start with step 1 and the source check in step 3. Finish the recording in step 2 after those checks. A supported automatic source, unattended sound cutoff and schedule replenishment are open feasibility questions. Keep going with independent tasks using isolated test fixtures if any experiment fails. Do not enable unattended use, invent times or substitute a weaker alarm to get a passing result.

## File map and verification commands

- `ShabbosTimer.xcodeproj` and `ShabbosTimer/Info.plist` own targets, entitlements and permission text.
- `ShabbosTimer/ShabbosTimerApp.swift` composes the dependencies and registers refresh.
- `ShabbosTimer/Audio/` owns the bundled recording and preview.
- `ShabbosTimer/Calendar/` owns validated weeks, event interpretation and cache.
- `ShabbosTimer/Alarms/` owns AlarmKit, reconciliation and coverage.
- `ShabbosTimer/Overview/` owns presentation and accessible controls.
- `ShabbosTimerTests/` and `ShabbosTimerUITests/` mirror the behavior under test.
- `docs/verification/` records evidence and `docs/family-setup.md` covers installation.

From the implementation worktree in zsh, list destinations after creating the project. Use an available iOS 26+ iPhone simulator UUID from the list.

```zsh
xcodebuild -list -project ShabbosTimer.xcodeproj
xcrun simctl list devices available
read 'SIMULATOR_ID?iPhone simulator UUID: '
project_args=(-project ShabbosTimer.xcodeproj -scheme ShabbosTimer -derivedDataPath "$PWD/.build/DerivedData")
run_timer_test() {
  xcodebuild "$project_args[@]" -destination "platform=iOS Simulator,id=$SIMULATOR_ID" test "-only-testing:$1"
}
```

For each checkbox covering multiple cases, repeat one failing assertion, one minimal change and one passing rerun per case. Import XCTest and `@testable import ShabbosTimer` in unit tests. Use compiling empty results or explicit unavailable errors for first red runs. Verify the named assertion failed, never count a build or simulator error as red. Refactor only on green. Stage just the named files, inspect `git diff --cached --check` and `git diff --cached`, then commit each tested increment with the message shown. Record failures honestly.

## 1. Determine whether the phone can stop ringing unattended

**Create** `ShabbosTimer.xcodeproj`, `ShabbosTimer/Info.plist`, `ShabbosTimer/ShabbosTimerApp.swift`, `ShabbosTimer/Alarms/SystemAlarm.swift`, `ShabbosTimerTests/SystemAlarmTests.swift`, `docs/verification/device.md`.

**Interface** `SystemAlarm.schedule(id: UUID, at: Date) async throws -> UUID` and `SystemAlarm.confirmed() throws -> [UUID: Date]` wrap the shared AlarmManager. Use `SystemAlarm.requestPermission() async throws -> Bool` only from initial setup.

- [ ] Create an iPhone SwiftUI application with shared scheme ShabbosTimer, hosted unit tests and UI tests. Set the deployment target to 26.0. Keep automatic signing off for simulator runs. Set NSAlarmKitUsageDescription to “Schedule your Friday and end-of-Shabbos reminders, even in Silent mode or Focus.” Run the destination commands above.
- [ ] In SystemAlarmTests, check that an actual fixed schedule survives the adapter unchanged. Start with an empty mapping. Test a relative schedule separately and exclude it.

```swift
func testFixedInstant() {
    let date = Date(timeIntervalSince1970: 1_800_000_000)
    XCTAssertEqual(SystemAlarm.fixedDate(.fixed(date)), date)
}
```

- [ ] Run `run_timer_test ShabbosTimerTests/SystemAlarmTests`. Expect nil versus the supplied date.
- [ ] Implement `static func fixedDate(_ schedule: Alarm.Schedule?) -> Date?`. In confirmed(), iterate `try AlarmManager.shared.alarms` and retain scheduled IDs with fixed dates. Propagate read errors. Do not turn denied access into an empty success.

```swift
guard case .fixed(let instant)? = schedule else { return nil }
return instant
```

- [ ] Rerun SystemAlarmTests. Expect the exact instant. Verify the usage description from the hosted bundle.
- [ ] On a permitted test phone, record the missing alarm as the initial failure of a debug-only “Test in two minutes” action. Request AlarmKit authorization once and schedule an isolated UUID at now + 120 seconds. Use a fixed alarm with a Stop control and no snooze. Start with the system sound to distinguish system behavior from the recording. Use the iOS 26.0 initializer when the newer alert initializer is unavailable.

```swift
struct ReminderMetadata: AlarmMetadata {}
let stop = AlarmButton(text: "Stop", textColor: .white, systemImageName: "stop.fill")
let alert = AlarmPresentation.Alert(title: "Shabbos Timer", stopButton: stop)
let attributes = AlarmAttributes(presentation: AlarmPresentation(alert: alert),
                                 metadata: ReminderMetadata(), tintColor: .orange)
let config = AlarmManager.AlarmConfiguration<ReminderMetadata>.alarm(
    schedule: .fixed(at), attributes: attributes, sound: .default)
return try await AlarmManager.shared.schedule(id: id, configuration: config).id
```

- [ ] Confirm the UUID and instant by readback. Lock the phone with Focus and Silent mode on. Log actual start, stop, repeats, system UI and manual intervention. Stop an overrun manually and mark it failed. Repeat with the final audio in step 2. Never rely on a suspended timer, snooze duration or a background wake at second 30.
- [ ] Compare a local Shortcuts trial using an automatic time trigger and one local playback on the same phone. Record locked playback, routing, recurrence, location and ability to schedule the exact changing dates. Reject a sunset approximation. If neither route passes, document the blocker and keep live family scheduling disabled. See [Apple’s AlarmKit sample](https://developer.apple.com/documentation/alarmkit/scheduling-an-alarm-with-alarmkit) and [Shortcuts triggers](https://support.apple.com/guide/shortcuts/apd932ff833f/ios).
- [ ] Checkpoint `Test fixed alarm scheduling and record locked-device behavior`. Mark absent device evidence unverified.

## 2. Validate the recording and preview independently

**Create** `ShabbosTimer/Audio/Shalom.wav`, `ShabbosTimer/Audio/Preview.swift`, `ShabbosTimerTests/AudioTests.swift`, `docs/verification/audio.md`. **Modify** `ShabbosTimer/Alarms/SystemAlarm.swift`.

**Interface** `@MainActor Preview.play() throws` and `Preview.stop()` own one AVAudioPlayer. SystemAlarm consumes the identical bundled filename.

- [ ] Add this throwing test, then run `run_timer_test ShabbosTimerTests/AudioTests`. Expect a missing resource.

```swift
let url = try XCTUnwrap(Bundle.main.url(forResource: "Shalom", withExtension: "wav"))
let file = try AVAudioFile(forReading: url)
XCTAssertEqual(Double(file.length) / file.processingFormat.sampleRate, 30, accuracy: 0.001)
let player = try AVAudioPlayer(contentsOf: url)
XCTAssertEqual(player.numberOfLoops, 0)
```

- [ ] Record or locally render a gentle instrumental performance of a verified usable traditional Shalom Aleichem tune. Document tune provenance, rights, instrument and listening check. Use moderate dynamics, 44,100 Hz mono PCM, 1,323,000 frames including the final release. Include the file in Copy Bundle Resources. Verify with `afinfo ShabbosTimer/Audio/Shalom.wav` and rerun AudioTests.
- [ ] Add a stop test using `let preview = Preview()`, `try preview.play()`, `preview.stop()` and `XCTAssertFalse(preview.isPlaying)`. Confirm failure with a no-op stop on a simulator with audio. Implement playback and stop using a retained player. Throw on missing resource or failed playback. Test end-of-track reset and repeated taps.

```swift
player.numberOfLoops = 0
guard player.play() else { throw CocoaError(.fileReadUnknown) }
// stop()
player.stop()
player.currentTime = 0
```

- [ ] Replace `sound: .default` with `sound: .named("Shalom.wav")`. Record the locked test with the app backgrounded, terminated and after restart plus first unlock. Require the correct melody once, no substitution, comfortable audibility from the next room and unattended silence after 30 seconds. Observe another minute for loops. Keep a failed result visible even when preview succeeds.
- [ ] Rerun AudioTests and SystemAlarmTests. Checkpoint `Bundle and verify Shalom Aleichem playback and independent preview`.

## 3. Confirm the calendar source before writing an importer

**Create** `docs/verification/source.md`, `ShabbosTimer/Calendar/Week.swift`, `ShabbosTimerTests/WeekTests.swift`.

**Interface** `Week: Codable, Equatable, Sendable` stores `candles: Date`, `shabbatEnd: Date` and `holidayEnds: [Date]` in consecutive order. `Week.times: [Date]` returns Friday then ending. Use only validated input outside tests.

- [ ] Run this source check directly after the temporary sound probe, before polishing audio. Inspect the [Highland Park export and terms](https://www.chabad.org/calendar/candlelighting_cdo/locationId/60035/locationType/2/jewish/Candle-Lighting.htm). Determine whether it is a renewable authorized feed or a finite download. Document URL provenance, permitted use, date coverage, timezone, holiday identifiers and whether Saturday end remains available during an overlap. Verify permission for the chosen distribution. A manual export is evidence only. Do not scrape or assume a subscription URL. If unavailable, proceed with synthetic fixtures and flag live data as blocked.
- [ ] Write the following synthetic test with a first implementation returning an empty array. Run `run_timer_test ShabbosTimerTests/WeekTests` and expect two missing instants.

```swift
let f = Date(timeIntervalSince1970: 1_800_000_000)
let s = f.addingTimeInterval(90_000)
let m = s.addingTimeInterval(172_800)
let week = Week(candles: f, shabbatEnd: s,
                holidayEnds: [s.addingTimeInterval(86_400), m])
XCTAssertEqual(week.times, [f.addingTimeInterval(-600), m.addingTimeInterval(60)])
```

- [ ] Implement the computed property below. Rerun WeekTests and cover empty, one-day and two-day extensions. Assert exactly two outputs and no Thursday alarm when Yom Tov precedes Shabbos.

```swift
[candles.addingTimeInterval(-600),
 (holidayEnds.last ?? shabbatEnd).addingTimeInterval(60)]
```

- [ ] Compare with Chabad winter, summer, both DST weekends and April 11–14, 2025. For that weekend expect Friday and Monday only. Use calendar days in America/Chicago for adjacency, never 86,400-second steps in production. Record any mismatch. Checkpoint `Calculate both reminders across consecutive holidays`.

## 4. Validate incoming weeks and keep the last usable cache

**Create** `ShabbosTimer/Calendar/CalendarSource.swift`, `ShabbosTimer/Calendar/WeekCache.swift`, `ShabbosTimerTests/SourceTests.swift`. **Consume** Week and the verified source contract from step 3.

**Interface** `CalendarSource.load() async throws -> [Week]`, `WeekCache.init(url: URL)`, `WeekCache.replace(_ weeks: [Week]) throws` and `WeekCache.read() throws -> [Week]`. Inject a local file URL in tests.

- [ ] Start with a synthetic Friday and Saturday in Chicago. Test a valid cached week followed by a rejected update. Run `run_timer_test ShabbosTimerTests/SourceTests`. Expect empty input to overwrite good data before validation.

```swift
let iso = ISO8601DateFormatter()
let week = Week(candles: try XCTUnwrap(iso.date(from: "2025-03-07T17:00:00-06:00")),
                shabbatEnd: try XCTUnwrap(iso.date(from: "2025-03-08T18:00:00-06:00")),
                holidayEnds: [])
let cache = WeekCache(url: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
try cache.replace([week])
XCTAssertThrowsError(try cache.replace([]))
XCTAssertEqual(try cache.read(), [week])
```

- [ ] For a verified source, map only documented events and explicit contiguous Yom Tov intervals into Week. Reject incomplete coverage, conflicting duplicates, unknown event meanings, mismatched location, invalid offsets and out-of-order dates. A missing holiday flag is never proof of an ordinary Saturday. For an unverified source make load throw `URLError(.resourceUnavailable)` and use synthetic data only in tests. Never present it as live.
- [ ] Validate Friday weekday 6 and Saturday weekday 7 with a Gregorian calendar using America/Chicago. Require one local calendar day between successive event dates, including each holiday. Require seven local calendar days between Fridays within continuous coverage. Merge overlapping valid weeks by local Friday before writing. Preserve valid future weeks outside the new range.

```swift
guard !weeks.isEmpty else { throw CocoaError(.fileReadCorruptFile) }
try JSONEncoder().encode(weeks).write(to: url, options: .atomic)
// read()
return try JSONDecoder().decode([Week].self, from: Data(contentsOf: url))
```

- [ ] Rerun SourceTests with offline, partial, stale, corrupted and location-mismatched responses. Assert no invalid replacement, no past alarm and no fabricated future date. Verify changing device timezone leaves both absolute instants unchanged. Checkpoint `Keep validated Highland Park weeks through failed refreshes`.

## 5. Schedule once and report gaps honestly

**Create** `ShabbosTimer/Alarms/Reconcile.swift`, `ShabbosTimer/Alarms/Refresh.swift`, `ShabbosTimerTests/ReconcileTests.swift`. **Modify** `ShabbosTimer/ShabbosTimerApp.swift` and `ShabbosTimer/Info.plist`.

**Interface** `missing(desired: [UUID: Date], confirmed: [UUID: Date], now: Date) -> [UUID]` consumes the stored mapping and SystemAlarm readback. `actor Refresh` exposes `run(now: Date) async throws -> [UUID: Date]`. Coalesce overlapping runs with one in-flight task.

- [ ] Run `run_timer_test ShabbosTimerTests/ReconcileTests` with this test against a naive implementation returning every ID. Expect a duplicate and a past event.

```swift
let now = Date(timeIntervalSince1970: 1_800_000_000)
let a = UUID(), b = UUID(), c = UUID()
let desired = [a: now, b: now.addingTimeInterval(60), c: now.addingTimeInterval(120)]
XCTAssertEqual(missing(desired: desired, confirmed: [b: desired[b]!], now: now), [c])
```

- [ ] Implement the filter and rerun. Persist one stable UUID per local Friday and reminder kind before scheduling. Read the phone first. Cancel only obsolete app-owned future IDs from a verified revision, confirm removal before replacement and re-read after every partial failure. Never cancel working alarms just because a fetch failed.

```swift
desired.filter { $0.value > now && confirmed[$0.key] != $0.value }
       .sorted { $0.value < $1.value }.map(\.key)
```

- [ ] Test twice with identical input, a corrected date, denied authorization, restart after partial write and capacity failure on the second alarm. Assert confirmed coverage ends before the first missing event, even when later events exist. Queue earliest first, stop at capacity and preserve prior successes. See [AlarmKit capacity](https://developer.apple.com/forums/thread/797158).
- [ ] Add a failing test that foreground and background requests share one run. Register a BGAppRefreshTask at launch, enable background fetch and list `family.shabbostimer.refresh` in BGTaskSchedulerPermittedIdentifiers. Submit the next request on each launch and refresh, cancel work on expiration and complete the task once. Request daily refresh while filling the entire verified horizon.

```swift
let request = BGAppRefreshTaskRequest(identifier: "family.shabbostimer.refresh")
request.earliestBeginDate = now.addingTimeInterval(24 * 60 * 60)
try BGTaskScheduler.shared.submit(request)
```

- [ ] Rerun ReconcileTests with a simulated clock advanced beyond coverage. Verify gaps are explicit. Test a real refresh without opening the app and record elapsed coverage. [Apple controls refresh timing](https://developer.apple.com/documentation/backgroundtasks/choosing-background-strategies-for-your-app). A simulation cannot prove indefinite operation. Checkpoint `Reconcile future alarms and expose incomplete coverage`.

## 6. Build the one-screen weekly overview

**Create** `ShabbosTimer/Overview/WeeklyView.swift` and `ShabbosTimerUITests/WeeklyViewTests.swift`. **Modify** `ShabbosTimer/ShabbosTimerApp.swift`.

**Interface** `WeeklyView` receives Week, confirmed dates, expected IDs, current time and Preview. Format absolute instants with America/Chicago and update on foreground, alarm changes and crossings of reminder times.

- [ ] Supply a debug-only launch fixture for the synthetic April 2025 overlap with a confirmed Friday and a missing Monday alarm. Disable real scheduling in fixture mode. Run `run_timer_test ShabbosTimerUITests/WeeklyViewTests`. Expect missing labels.

```swift
let app = XCUIApplication()
app.launchArguments = ["-fixture", "passover-gap"]
app.launch()
XCTAssertTrue(app.staticTexts["Highland Park, Illinois"].exists)
XCTAssertTrue(app.staticTexts["Monday, April 14"].exists)
XCTAssertTrue(app.staticTexts["Needs attention"].exists)
XCTAssertTrue(app.buttons["Test Sound"].exists)
```

- [ ] Build a native scrolling layout with ivory and dark variants, gold candles, system text and a large next reminder. Separate candle lighting, Saturday end, delayed end and alarm times. Show “Yom Tov continues through Monday” for the two-day fixture. Use the matching ID and instant for each status. Mark expired times “Past”. Roll forward after the ending playback window.
- [ ] Render a separate unavailable state for missing verified data. Pair icons with words, show last covered date and include the exact calendar credit. Keep preview independent of pending alarms.

```swift
Label(confirmed[id] == instant ? "Scheduled" : "Needs attention",
      systemImage: confirmed[id] == instant ? "checkmark.circle" : "exclamationmark.triangle")
Text("Shabbat times provided by Chabad.org/ShabbatTimes")
```

- [ ] Rerun WeeklyViewTests. Check normal, denied, missing, expired and postponed cases, largest Dynamic Type, VoiceOver order, Dark Mode and preview interruption. Confirm no schedule changes after preview. Checkpoint `Show the weekly schedule and verified alarm status`.

## 7. Verify and prepare family installation

**Create** `docs/family-setup.md`. **Update** `docs/verification/device.md` and `docs/verification/source.md`. Consume the reviewed release build and device observations.

- [ ] Run code review on all changed files. Check for leaked credentials, hidden test data, unjustified permissions and accidental network transmission. Run the whole suite and an unsigned device build.

```zsh
git diff --check
xcodebuild "$project_args[@]" -destination "platform=iOS Simulator,id=$SIMULATOR_ID" test
xcodebuild "$project_args[@]" -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
git status --short
```

- [ ] Verify installation, one-time authorization, sound audibility, schedule readback, airplane mode and reboot on the first approved phone. Repeat on the second if it will be used. Record phone model, OS, expected and observed times, stop time, repeat count and remaining coverage. Record any unavailable test explicitly.
- [ ] Document initial setup, how to identify a scheduling gap and how to disable alarms. Compare [unlisted delivery](https://developer.apple.com/support/unlisted-app-distribution/) with the tested local route. Unlisted links can be shared outside the family. Resolve calendar rights before submission. Exclude expiring test installs from the final solution. Do not submit, purchase or publish.
- [ ] Report build, physical verification and family availability separately. Mark the family release blocked for any unmet hard requirement. Checkpoint `Document family setup and verified release limits`.

## Milestone forecast

Measure from implementation start. The first checkpoint is a temporary locked-phone alarm and source inspection. Next come the two verified reminder instants, followed by confirmed scheduling, the single-screen build and final melody, then device and distribution validation. Report measured elapsed time at the first checkpoint and revise estimates from that evidence. The first build does not depend on external review. Unattended endurance and approval have no guaranteed completion date.
