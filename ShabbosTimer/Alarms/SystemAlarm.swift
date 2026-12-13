import AlarmKit
import Foundation

enum SystemAlarm {
    static func fixedDate(_ schedule: Alarm.Schedule?) -> Date? {
        guard case .fixed(let date)? = schedule else { return nil }
        return date
    }
}

import SwiftUI
import ActivityKit

private struct ReminderMetadata: AlarmMetadata {}

extension SystemAlarm {
    @MainActor static var store: AlarmStore {
        AlarmStore(read: {
            var scheduled = [UUID: Date]()
            for alarm in try AlarmManager.shared.alarms where alarm.state == .scheduled {
                scheduled[alarm.id] = fixedDate(alarm.schedule)
            }
            return scheduled
        }, cancel: { try AlarmManager.shared.cancel(id: $0) }, add: { id, date in
            let alert: AlarmPresentation.Alert
            if #available(iOS 26.1, *) {
                alert = .init(title: "Shabbos Timer")
            } else {
                let stop = AlarmButton(text: "Stop", textColor: .white, systemImageName: "stop.fill")
                alert = .init(title: "Shabbos Timer", stopButton: stop)
            }
            let attributes = AlarmAttributes(presentation: AlarmPresentation(alert: alert),
                                             metadata: ReminderMetadata(), tintColor: .orange)
            let config = AlarmManager.AlarmConfiguration<ReminderMetadata>.alarm(
                schedule: .fixed(date), attributes: attributes, sound: .named("Shalom.wav"))
            _ = try await AlarmManager.shared.schedule(id: id, configuration: config)
        })
    }
}
