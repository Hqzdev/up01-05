import Foundation

struct Draft: Equatable {
    var employee = ""
    var steel = ""
    var tons = ""
    var cutting = ""

    func submit(to ledger: inout Ledger, now: Date = .now) -> String {
        let clock = now.formatted(.verbatim("\(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits)", timeZone: .current, calendar: .current))
        let name = employee.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        let cut = cutting.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let grade = Steel(rawValue: steel.trimmingCharacters(in: .whitespacesAndNewlines)),
           ["да", "нет"].contains(cut) {
            let order = Order(employee: name, steel: grade, tons: tons, cutting: cut == "да")
            if let price = order.amount {
                let entry = order.entry(time: clock)
                ledger.history.append(entry)
                ledger.log.append("[INFO] " + entry)
                return "Заказ в производство: " + price.description
            }
        }
        ledger.log.append("[ERROR] " + [clock, name].filter { !$0.isEmpty }.joined(separator: ", ") + " — Ввод не принят")
        return "Ввод не принят"
    }
}

struct Ledger: Codable, Equatable {
    var history: [String] = []
    var log: [String] = []

    mutating func clear() {
        history.removeAll()
        log.append("[INFO] " + Date.now.formatted(date: .omitted, time: .shortened) + " — История очищена")
    }
}

struct LedgerFile {
    let url: URL
    init(folder: URL = .applicationSupportDirectory) {
        url = folder.appendingPathComponent("prolet.json")
    }
    func read() throws -> Ledger {
        guard FileManager.default.fileExists(atPath: url.path) else { return Ledger() }
        return try JSONDecoder().decode(Ledger.self, from: Data(contentsOf: url))
    }
    func save(_ ledger: Ledger) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(ledger).write(to: url, options: .atomic)
    }
}
