import Combine
import SwiftUI

@MainActor
final class PhoneModel: ObservableObject {
    @Published var draft = Draft() {
        didSet { if ready && !scanning { message = "" } }
    }
    @Published private(set) var ledger = Ledger()
    @Published private(set) var message = ""
    @Published private(set) var ready = false
    @Published private(set) var scanning = false
    @Published var showLog = false
    private let file: LedgerFile
    private var receiver = Receiver()

    init(file: LedgerFile = LedgerFile()) {
        self.file = file
        do { ledger = try file.read(); ready = true }
        catch { message = "Ошибка чтения файла. Данные защищены от перезаписи." }
    }
    private func save(_ next: Ledger, message result: String) {
        guard ready else { return }
        do {
            try file.save(next)
            ledger = next
            message = result
        } catch { message = "Ошибка сохранения. Проверьте свободное место." }
    }
    func calculate() {
        var next = ledger
        let result = draft.submit(to: &next)
        save(next, message: result)
        showLog = false
    }
    func clear() {
        var next = ledger
        next.clear()
        save(next, message: "")
        showLog = false
    }
    func start() {
        receiver = Receiver()
        message = receiver.status
        scanning = true
        showLog = false
    }
    func stop(_ reason: String) {
        guard scanning else { return }
        scanning = false
        message = reason
    }
    func accept(_ code: String) {
        guard scanning else { return }
        if let next = receiver.accept(code) {
            scanning = false
            draft = Draft()
            save(next, message: receiver.status)
        } else if message != receiver.status { message = receiver.status }
    }
}
