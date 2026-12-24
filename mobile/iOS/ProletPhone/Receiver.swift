import Foundation

struct Receiver {
    private var id: UUID?
    private var count = 0
    private var historyCount = 0
    private var next = 1
    private var parts: [Int:String] = [:]
    private var ended = false
    private(set) var status = "Ждём начало"

    mutating func accept(_ raw: String) -> Ledger? {
        let f = raw.split(separator: "|", maxSplits: 5, omittingEmptySubsequences: false)
        guard f.count >= 5, f[0] == "P05", let key = UUID(uuidString: String(f[1])),
              let n = Int(f[2]), (0...999999).contains(n), let h = Int(f[3]), (0...n).contains(h),
              let i = Int(f[4]), (0...n+1).contains(i) else { return nil }
        if i == 0 && id == nil {
            id = key
            count = n
            historyCount = h
        }
        guard id == key, count == n, historyCount == h else { return nil }
        if i == n + 1 { ended = true }
        else if i > 0, f.count == 6, !f[5].isEmpty, parts[i] == nil {
            parts[i] = String(f[5])
        }
        while parts[next] != nil { next += 1 }
        if next <= n {
            status = "Ждём кусок " + String(next)
            return nil
        }
        guard ended else { status = "Ждём конец"; return nil }
        let lines = (0..<n).compactMap { parts[$0+1] }
        status = "Приём закончен"
        return Ledger(history: Array(lines.prefix(h)), log: Array(lines.dropFirst(h)))
    }
}
