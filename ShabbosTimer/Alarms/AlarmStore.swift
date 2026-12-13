import Foundation

@MainActor struct AlarmStore {
    let read: () throws -> [UUID: Date]
    let cancel: (UUID) throws -> Void
    let add: (UUID, Date) async throws -> Void
    func sync(_ weeks: [Week], now: Date) async -> [UUID: Date] {
        guard let existing = try? read() else { return [:] }
        let desired = weeks.flatMap { week in
            week.times.enumerated().map { (week.id(for: $0.offset), $0.element) }
        }
        do {
            for (id, date) in desired {
                if let old = existing[id], old > now, old != date {
                    try cancel(id)
                }
            }
            for (id, date) in desired where date > now && existing[id] != date {
                try Task.checkCancellation()
                try await add(id, date)
            }
        } catch {
            // Read back partial results. The next refresh retries missing dates.
        }
        return (try? read()) ?? [:]
    }
}

extension Week {
    func id(for index: Int) -> UUID {
        // A correction to the time must replace the alarm for the same local Friday.
        let day = Int(Source.calendar.startOfDay(for: candles).timeIntervalSince1970 / 86400)
        return UUID(uuidString: String(format: "60035000-0000-4000-8000-%012lld", Int64(day * 2 + index)))!
    }
}
