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
    var employee = ""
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

