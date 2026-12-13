import AlarmKit
import Foundation

enum SystemAlarm {
    static func fixedDate(_ schedule: Alarm.Schedule?) -> Date? {
        guard case .fixed(let date)? = schedule else { return nil }
        return date
    }
}
