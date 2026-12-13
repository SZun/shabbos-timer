import Foundation

struct WeekCache {
    let url: URL

    func merge(_ weeks: [Week], now: Date) throws {
        let usable = weeks.filter { $0.completeAt > now }
        let cal = Source.calendar
        guard let horizon = cal.date(byAdding: .day, value: 7, to: cal.startOfDay(for: now)),
              usable.contains(where: { $0.candles < horizon }) else { throw URLError(.cannotParseResponse) }
        let saved = (try? read(now: now)) ?? []
        var indexed = [Date: Week]()
        for week in saved + usable {
            indexed[Source.calendar.startOfDay(for: week.candles)] = week
        }
        let merged = indexed.values.sorted { $0.candles < $1.candles }
        guard let first = merged.first else { throw URLError(.cannotParseResponse) }
        var consecutive = [first]
        if merged.count > 1, let next = cal.date(byAdding: .day, value: 7, to: first.candles),
           cal.isDate(merged[1].candles, inSameDayAs: next) {
            consecutive.append(merged[1])
        }
        try JSONEncoder().encode(consecutive).write(to: url, options: .atomic)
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
