import Foundation

let path = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
let records = Records(directory: path)
let initial = try records.load()
defer { try? FileManager.default.removeItem(at: path) }
precondition(initial.isEmpty)
var order = Order(employee: "Ярослав", tons: "2")
precondition(order.amount == 148000)
try records.submit(order)
for invalid in ["0", "-1", "2т", "", "2.3.4"] {
    order.tons = invalid
    precondition(order.amount == nil)
}
try records.submit(order)
order.tons = "2"
order.cutting = true
order.employee = ""
precondition(order.amount == 154000)
try records.submit(order)
let saved = try Records(directory: path).load()
precondition(saved.count == 2 && saved[1].hasSuffix("С245, 2, да — Заказ в производство: 154000"))
order.steel = .c345
order.tons = "1,5"
precondition(order.amount == 127500)
order.steel = .stainless
order.tons = "0.5"
order.cutting = false
precondition(order.amount == 95000)
order.steel = .c245
order.tons = "0,00001"
precondition(order.amount?.description == "0.74")
try records.clear()
let cleared = try records.load()
let journal = try String(contentsOf: path.appendingPathComponent("journal.log"), encoding: .utf8)
precondition(cleared.isEmpty && journal.contains("[ERROR]") && journal.contains("148000") && journal.contains("154000") && journal.contains("История очищена"))
print("Расчёты, история и журнал проверены")
