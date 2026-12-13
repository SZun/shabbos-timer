# Shabbos Timer

<img align="right" width="245" src="docs/weekly-overview.png" alt="Sample schedule showing a Friday reminder and a delayed Monday reminder for Yom Tov">

An iPhone app for **Highland Park, Illinois** that plays *Shalom Aleichem* before candle lighting and after Shabbos. One screen shows the next two weekends, the calendar times, and which alarms the phone has confirmed.

**Friday** · The piano starts 10 minutes before candle lighting.

**Saturday** · The ending reminder is set for one minute after Shabbos ends.

**When Yom Tov follows Shabbos** · The ending reminder moves to one minute after the last consecutive day of Yom Tov. If the holiday runs through Monday, the phone schedules one ending alarm on Monday. Friday’s reminder stays in place even when Yom Tov has already begun.

All dates follow Highland Park time, including when the phone travels. The app uses ZIP code 60035 and needs no location permission or account.

[Try the demo](#try-the-demo) · [Set up an iPhone](#set-up-an-iphone) · [Run the tests](#run-the-tests)

<br clear="right">

## Try the demo

Open [ShabbosTimer.xcodeproj](ShabbosTimer.xcodeproj) in Xcode with the iOS 26 SDK or newer. The project and shared scheme are checked in. No package installation or project generation is required.

1. Select the **ShabbosTimer** scheme and an iPhone simulator running iOS 26 or later.
2. In **Product → Scheme → Edit Scheme → Run → Arguments**, add `-demo` under **Arguments Passed On Launch**.
3. Press **⌘R**. The sample schedule shows a holiday delay and a missing alarm without scheduling real alarms. Tap **Test Sound** to preview the piano.

Uncheck `-demo` before using live dates. The sample is available in Debug builds only.

## Set up an iPhone

1. In **Signing & Capabilities**, select your development team and use an available bundle identifier. Select the paired iPhone and run the app.
2. Allow alarms when prompted. Reminders default to on. If you turn them off, the app remembers your choice.
3. Compare both weekends with [Chabad’s Highland Park calendar](https://www.chabad.org/calendar/candlelighting_cdo/locationId/60035/locationType/2/jewish/Candle-Lighting.htm). Look for **Scheduled** beside each future reminder. **Scheduled through** shows where confirmed coverage ends.
4. Try **Test Sound** at a comfortable media volume. The preview works in Silent mode.

> [!IMPORTANT]
> This is a development build. The piano clip lasts 30 seconds, but a system alarm may repeat until stopped. Unattended stopping and weekly background renewal still need real-world verification. Free development signing expires after seven days. See the [phone setup guide](docs/family-setup.md) and [device test results](docs/verification/device.md).

## How the schedule stays current

The app reads the Highland Park calendar when opened and saves up to two consecutive weekends on the phone. It asks iOS to refresh after the ending reminder’s 30-second playback window. If only one weekend is available on Saturday night, it requests another check for **Sunday at 8 a.m. Central**. iOS decides when background work runs.

If the calendar is unavailable, the app keeps saved dates. Pull down to retry. If the website asks for browser verification, open the calendar link and paste the page text, including the city and dates, into the app. See [calendar checks](docs/verification/source.md).

## Run the tests

From the repository root, use an installed iPhone simulator. Replace `iPhone 17` with your simulator’s name if needed.

```sh
xcodebuild -project ShabbosTimer.xcodeproj -scheme ShabbosTimer \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -derivedDataPath .build/Tests -parallel-testing-enabled NO test
```

The suite checks calendar parsing, holiday transitions, offline recovery, scheduling retries, the piano clip, and the weekly overview. To check the Release build without signing a device app, run the following command.

```sh
xcodebuild -project ShabbosTimer.xcodeproj -scheme ShabbosTimer \
  -configuration Release -destination 'generic/platform=iOS' \
  -derivedDataPath .build/Release CODE_SIGNING_ALLOWED=NO build
```

## Project guide

| Area | Where to start |
| --- | --- |
| Calendar parsing and saved weeks | [Calendar](ShabbosTimer/Calendar) |
| AlarmKit scheduling and confirmation | [Alarms](ShabbosTimer/Alarms) |
| Permissions, refresh and retries | [Reminders.swift](ShabbosTimer/Reminders.swift) |
| SwiftUI screen and sound preview | [Overview](ShabbosTimer/Overview) · [Audio](ShabbosTimer/Audio) |
| Project configuration | [XcodeGen specification](project.yml) |
| Tests | [Unit tests](ShabbosTimerTests) · [UI tests](ShabbosTimerUITests) |

## Credits

Shabbat times provided by Chabad.org/ShabbatTimes

The bundled piano excerpt comes from [*Shalom Aleichem* by leberch](https://pixabay.com/music/solo-piano-shalom-aleichem-445179/). See the [audio notes](docs/verification/audio.md) for the license and editing details.
