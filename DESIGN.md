# Shabbos Timer

## Who it’s for

The first user is the developer’s mother. His father may use it too.
The app may also be shared privately with a small circle of family and friends.
It will be free, with no public listing or commercial release. Choose the installation method that works most reliably without ongoing maintenance by the family. Both an unlisted App Store link and a local solution are acceptable.

## Weekly reminders

Follow [Chabad’s Highland Park calendar](https://www.chabad.org/calendar/candlelighting_cdo/locationId/60035/locationType/2/jewish/Candle-Lighting.htm) for ZIP code 60035.
Use the [reminder times](GLOSSARY.md). Each tone must play for 30 seconds and stop without a tap, including with the phone locked, Silent mode on and Focus active.
Include the required credit when sharing times with the group.

> Shabbat times provided by Chabad.org/ShabbatTimes

## Sound

Use the same gentle instrumental rendition of *Shalom Aleichem* for both reminders. Each playback lasts 30 seconds and ends on its own.

Aim for moderate volume. During setup, put the locked phone in its usual spot with Silent mode and Focus enabled. Confirm that the listener can clearly hear the melody from a nearby room at a comfortable level.

## When Shabbos and Yom Tov are consecutive

If Yom Tov is already underway on Friday, keep the Friday reminder ten minutes before Chabad’s Shabbos candle-lighting time. For a holiday starting Thursday evening, expect no Thursday alarm and exactly one Friday reminder.

Schedule exactly one ending reminder. If Yom Tov immediately follows Shabbos, skip the Saturday tone and wait until one minute after Chabad’s Highland Park end time for the last consecutive day of Yom Tov. Standalone holidays receive no reminders.

For a calendar test, use the opening days of Passover 2025 in Illinois. [Passover began Saturday night, April 12](https://www.chabad.org/calendar/view/day.asp?show=8&tdate=4%2F12%2F2025). Expect no ending tone Saturday or Sunday and one on [Monday, April 14](https://www.chabad.org/calendar/view/day.asp?tdate=4%2F14%2F2025), after the second day ends.

## Weekly overview

Use native SwiftUI controls and system typography on a warm ivory background. A small pair of Shabbos candles with muted gold flames sits beside the title. Use high-contrast text and adapt the palette for Dark Mode.

Lead with the next reminder’s weekday and time. Group each reminder with its calendar event and use explicit labels so the alarm time is easy to distinguish from candle lighting or the end of Shabbos. Pair each status icon with text. Support Dynamic Type, scrolling at large text sizes and VoiceOver. Place a Test Sound button below the schedule. Let the listener stop the preview without altering either alarm.

Show Highland Park, Illinois, the dates and times of both calendar events, each reminder time and its scheduling status on one screen. Show “Scheduled” only when the phone confirms the matching alarm. If one reminder fails, identify which one needs attention.

When Yom Tov follows Shabbos, keep Saturday’s Shabbos end time visible. Show the Yom Tov end time and the actual date and time of the postponed reminder, with a short explanation of the delay.

## One-time setup

Target iOS 26 or later. Both iPhones support iOS 26. Check the installed version on each phone and update if needed before testing.

After initial setup and permissions, neither parent should have to reopen the app, import dates, dismiss alerts, renew signing or reinstall. The app must obtain future times and schedule both alarms automatically.

## One continuous development session

Work through the steps below in one session. Use short red, green and refactor cycles for each behavior. Run checks after each step and continue without routine approval pauses. Keep all project files and any worktrees inside the Shabbos Timer folder.

If a device or external approval is unavailable, continue independent work and document what remains unverified. Do not claim that a scheduled alarm proves audible playback or that a successful initial install proves long-term operation.

### Build and verification order

1. Compare a native app using [unlisted distribution](https://developer.apple.com/support/unlisted-app-distribution/) with a local Shortcuts automation against the same hands-free requirements. Unlisted distribution requires Apple approval and anyone with the link can download the app. Exclude ad hoc builds from long-term use because signing expires.
2. Test [AlarmKit](https://developer.apple.com/documentation/alarmkit/scheduling-an-alarm-with-alarmkit) on a physical iPhone with the app closed. Measure when the tone starts and stops, and verify the alarm clears without interaction. A 30-second audio file alone does not prove the alarm stops.
3. Validate an automatic source against Chabad across seasons, daylight saving changes and holiday overlaps. Apply offsets to the published local times. Cache future dates for offline use.
4. Test replenishment with limited [alarm capacity](https://developer.apple.com/forums/thread/797158), missed [background refreshes](https://developer.apple.com/documentation/backgroundtasks/choosing-background-strategies-for-your-app), network failures and restarts. Verify that retries never duplicate alarms and identify when coverage could run out.
5. Build the weekly overview and sound preview. Verify large text, VoiceOver, permission failures and the postponed ending reminder.
6. Review the changes, run the full test suite and build, and prepare family setup instructions. Record physical device results separately from simulator checks.
