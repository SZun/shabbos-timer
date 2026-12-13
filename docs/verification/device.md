# Device verification • December 13, 2026

The Xcode simulator run passed 11 unit tests and one UI test. The app displayed Highland Park reminders for December 18–19 and 25–26. The simulator reported background refresh unavailable. The unsigned Release build passed. The signed development build installed over the local network on an iPhone 14. The initial launch required developer trust. Its development profile expires December 20.

The installed bundle’s piano file matched the processed audio byte for byte. It contains 1,323,000 mono frames at 44,100 Hz. An alarm can repeat the sound. A 30-second file only establishes the clip duration.

## Physical checks

- Confirm permission, four fixed dates by AlarmKit readback and successful submission of the refresh request.
- Verify on a locked phone with Silent mode and Focus active. Measure the audible start and end, wait a further minute for looping and record any intervention. Repeat with the app closed, after reboot and first unlock, and offline.
- Verify a new week appears without a foreground launch. Check cached coverage when the website is unavailable and repeat on the second phone if applicable.
- Unattended stopping, background renewal, nearby-room volume and maintenance-free installation remain unverified. Do not rely on the trial as the only reminder.
