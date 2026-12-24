import Foundation

enum Steel: String, CaseIterable {
    case c245 = "С245", c345 = "С345", stainless = "Нержавеющая"

    var price: Decimal {
        switch self {
        case .c245: return 74000
        case .c345: return 81000
        case .stainless: return 190000
        }
    }
}

struct Order: Equatable {
    var employee = NSUserName()
    var steel = Steel.c245
    var tons = ""
    var cutting = false

    var amount: Decimal? {
        let value = tons.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        guard value.range(of: #"^[0-9]+(\.[0-9]+)?$"#, options: .regularExpression) != nil,
              var mass = Decimal(string: value, locale: Locale(identifier: "en_US_POSIX")),
              mass > 0, value.filter({ $0.isNumber }).count <= 32 else { return nil }
        var price = steel.price
        var fee = Decimal(cutting ? 6000 : 0)
        var subtotal = Decimal(), total = Decimal()
        guard NSDecimalMultiply(&subtotal, &mass, &price, .plain) == .noError,
              NSDecimalAdd(&total, &subtotal, &fee, .plain) == .noError else { return nil }
        return total
    }

    func entry(time: String) -> String {
        let name = employee.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        let prefix = [time, name].filter { !$0.isEmpty }.joined(separator: ", ")
        guard let amount else { return prefix + " — Ввод не принят" }
        let fields = [prefix, steel.rawValue, tons.trimmingCharacters(in: .whitespacesAndNewlines), cutting ? "да" : "нет"]
        return fields.joined(separator: ", ") + " — Заказ в производство: " + amount.description
    }
}

struct Records {
    let directory: URL
    private var history: URL { directory.appendingPathComponent("history.txt") }
    private var journal: URL { directory.appendingPathComponent("journal.log") }

    init(directory: URL = URL.applicationSupportDirectory.appendingPathComponent("Prolet")) {
        self.directory = directory
    }

    func load() throws -> [String] {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        guard FileManager.default.fileExists(atPath: history.path) else { return [] }
        return try String(contentsOf: history, encoding: .utf8).split(separator: "\n").map(String.init)
    }

    private func append(_ text: String, to file: URL) throws {
        let data = Data((text + "\n").utf8)
        if !FileManager.default.fileExists(atPath: file.path) {
            try data.write(to: file, options: .withoutOverwriting)
            return
        }
        let handle = try FileHandle(forWritingTo: file)
        defer { try? handle.close() }
        try handle.seekToEnd()
        try handle.write(contentsOf: data)
    }

    private var time: String {
        Date.now.formatted(.verbatim("\(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits)", timeZone: .current, calendar: .current))
    }

    func submit(_ order: Order) throws {
        let line = order.entry(time: time)
        if order.amount != nil {
            try append(line, to: history)
            try append("[INFO] " + line, to: journal)
        } else {
            try append("[ERROR] " + line, to: journal)
        }
    }

    func logLines() throws -> [String] {
        guard FileManager.default.fileExists(atPath: journal.path) else { return [] }
        return try String(contentsOf: journal, encoding: .utf8).split(separator: "\n").map(String.init)
    }

    func clear() throws {
        try Data().write(to: history, options: .atomic)
        try append("[INFO] " + time + " — История очищена", to: journal)
    }
}
