import Foundation

let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
defer { try? FileManager.default.removeItem(at: folder) }
let file = LedgerFile(folder: folder)
var data = try file.read()
var draft = Draft(employee:"Ярослав", steel:"С245", tons:"2", cutting:"нет")
precondition(draft.submit(to:&data).hasSuffix("148000"))
draft.cutting = "может"
precondition(draft.submit(to:&data) == "Ввод не принят")
precondition(data.history.count == 1 && data.log.last!.hasPrefix("[ERROR]"))
draft.employee = ""
draft.cutting = "да"
precondition(draft.submit(to:&data).hasSuffix("154000"))
try file.save(data)
let loaded = try file.read()
precondition(loaded == data)
data.clear()
precondition(data.history.isEmpty && data.log.count == 4)
var reader = Receiver()
let session = "P05|" + UUID().uuidString + "|4|2|"
let frames = loaded.history + Array(loaded.log.prefix(2))
for i in [0,1,1,3,4,5,0] {
    let value = session + String(i) + ((1...4).contains(i) ? "|" + frames[i-1] : "")
    precondition(reader.accept(value) == nil)
}
precondition(reader.status == "Ждём кусок 2")
precondition(reader.accept("P05|broken") == nil)
precondition(reader.accept(session + "2|" + frames[1])?.history == loaded.history)
precondition(reader.status == "Приём закончен")
print("Расчёт, отказ, пустое имя, файл, очистка, дубли и пропуск QR — успешно")

let compact = "P05Z|eJyrVsrILC7JL6pUslKIVrqw0MjEVKFGwdDEwsDAQClWR0EpJz8dLBXt6efmH6uArqIWAIl6Ers="
var scanner = Receiver()
precondition(scanner.accept(String(compact.dropLast(4))) == nil)
precondition(scanner.accept(compact) == Ledger(history: ["С245 | 148000"], log: ["[INFO] С245 | 148000"]))
print("Один QR-код и обрыв данных — успешно")
