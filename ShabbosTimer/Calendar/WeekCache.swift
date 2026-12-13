import Foundation

struct WeekCache {
    let url: URL

    func merge(_ weeks: [Week], now: Date) throws {
        let usable = weeks.filter { $0.completeAt > now }
        guard !usable.isEmpty else { throw URLError(.cannotParseResponse) }
        let saved = (try? read(now: now)) ?? []
        var indexed = [Date: Week]()
        for week in saved + usable {
            indexed[Source.calendar.startOfDay(for: week.candles)] = week
        }
        let merged = indexed.values.sorted { $0.candles < $1.candles }
        try JSONEncoder().encode(Array(merged.prefix(2))).write(to: url, options: .atomic)
    }

    func read(now: Date) throws -> [Week] {
        let weeks = try JSONDecoder().decode([Week].self, from: Data(contentsOf: url))
        return weeks.filter { $0.completeAt > now }
    }
}

extension Week {
    var completeAt: Date { times[1].addingTimeInterval(30) }

    static func refresh(_ weeks: [Week], now: Date) -> Date {
        let retry = now.addingTimeInterval(6 * 3600)
        guard let first = weeks.first else { return retry }
        return weeks.count >= 2 ? first.completeAt : min(first.completeAt, retry)
    }
}
