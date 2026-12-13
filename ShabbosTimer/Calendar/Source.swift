import Foundation

struct Week: Codable, Equatable {
    let candles, shabbatEnd, finalEnd: Date
    var times: [Date] { [candles.addingTimeInterval(-600), finalEnd.addingTimeInterval(60)] }
}

enum Source {
    static let zone = TimeZone(identifier: "America/Chicago")!
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }

    static func parse(_ html: String) throws -> [Week] {
        let text = html.replacingOccurrences(of: #"<[^>]+>"#, with: " ", options: .regularExpression)
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.timeZone = zone
        format.dateFormat = "EEEE, MMMM d, yyyy h:mm a"
        let dates = text.matches(of: /(?:Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday), [A-Za-z]+ \d{1,2}, \d{4}/)
        guard text.contains("Highland Park, IL 60035") else { throw URLError(.cannotParseResponse) }
        var days = [Date: (label: String, time: Date)]()
        for (index, match) in dates.enumerated() {
            let end = index + 1 < dates.count ? dates[index+1].range.lowerBound : text.endIndex
            let block = text[match.range.upperBound..<end]
            guard let event = block.firstMatch(of: /(Light (?:Shabbat (?:and Holiday )?|Holiday )?Candles (?:at|after)|(?:Shabbat(?: and Holiday)?|Holiday) Ends(?: at)?) (\d{1,2}:\d{2} [AP]M)/),
                  let date = format.date(from: "\(match.output) \(event.2)"),
                  format.string(from: date) == "\(match.output) \(event.2)" else { continue }
            let key = calendar.startOfDay(for: date)
            if let old = days[key], old.time != date || old.label != event.1 { throw URLError(.badServerResponse) }
            days[key] = (String(event.1), date)
        }
        var result = [Week]()
        for friday in days.keys.sorted() where calendar.component(.weekday, from: friday) == 6 {
            guard let start = days[friday], start.label.hasSuffix("Candles at"),
                  var day = calendar.date(byAdding: .day, value: 1, to: friday),
                  var event = days[day] else { continue }
            let saturday = event.time
            while event.label.hasSuffix("Candles after") {
                guard let next = calendar.date(byAdding: .day, value: 1, to: day),
                      let following = days[next] else { throw URLError(.cannotParseResponse) }
                day = next
                event = following
            }
            guard event.label.contains("Ends"),
                  event.time == saturday ? event.label.contains("Shabbat") : event.label.contains("Holiday")
            else { throw URLError(.cannotParseResponse) }
            result.append(Week(candles: start.time, shabbatEnd: saturday, finalEnd: event.time))
        }
        guard !result.isEmpty else { throw URLError(.cannotParseResponse) }
        return result
    }
}
