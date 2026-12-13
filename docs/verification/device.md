# Device verification • December 13, 2026

The Xcode simulator run passed 11 unit tests and one UI test. The app displayed Highland Park reminders for December 18–19 and 25–26. The simulator reported background refresh unavailable. The unsigned Release build passed. The signed development build installed over the local network on an iPhone 14. The initial launch required developer trust. Its development profile expires December 20.

The installed bundle’s piano file matched the processed audio byte for byte. It contains 1,323,000 mono frames at 44,100 Hz. An alarm can repeat the sound. A 30-second file only establishes the clip duration.

## Physical checks

- Confirm permission, four fixed dates by AlarmKit readback and successful submission of the refresh request.
- Verify on a locked phone with Silent mode and Focus active. Measure the audible start and end, wait a further minute for looping and record any intervention. Repeat with the app closed, after reboot and first unlock, and offline.
- Verify a new week appears without a foreground launch. Check cached coverage when the website is unavailable and repeat on the second phone if applicable.
- Unattended stopping, background renewal, nearby-room volume and maintenance-free installation remain unverified. Do not rely on the trial as the only reminder.

## Follow-up on the trusted iPhone

The updated signed build installed and launched. AlarmKit reported authorized, enabled, four confirmed alarms and a successful refresh submission for December 19 at 5:09:30 p.m. Chicago time. The confirmed reminders were December 18 at 3:51 p.m., December 19 at 5:09 p.m., December 25 at 3:55 p.m. and December 26 at 5:13 p.m. All 15 simulator tests passed and Release built successfully. The playback category was verified in a test. The user confirmed the preview played in Silent mode. Unattended alarm playback and rollover still need observation.

Shabbat times provided by Chabad.org/ShabbatTimes
