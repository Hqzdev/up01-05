import SwiftUI

struct PhoneView: View {
    @ObservedObject var model: PhoneModel
    @State private var confirming = false
    @State private var clearing = false
    @FocusState private var focused: Bool
    private let purple = Color(red: 0.39, green: 0.23, blue: 0.75)
    private let version = Bundle.main.url(forResource: "VERSION", withExtension: nil)
        .flatMap { try? String(contentsOf: $0, encoding: .utf8) }?.trimmingCharacters(in: .whitespacesAndNewlines)
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    #if os(macOS)
                    if let url = Bundle.main.url(forResource: "Steel", withExtension: "png"),
                       let icon = NSImage(contentsOf: url) {
                        Image(nsImage: icon).resizable().frame(width: 48, height: 48)
                    }
                    #else
                    Image("Steel").resizable().frame(width: 48, height: 48)
                    #endif
                    Text("Завод металлоконструкций «Пролёт»").font(.subheadline.bold()).fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    Text(version ?? "").font(.caption.monospaced()).foregroundStyle(.secondary)
                }
                Text("Цеху металлоконструкций нужен заказ в производство: марка стали, тонны и нужна ли резка")
                    .font(.footnote).foregroundStyle(.secondary)
                Text("Заказ в производство").font(.title2.bold())
                if model.scanning {
                    #if os(iOS)
                    Camera(onCode: model.accept, onError: model.stop)
                        .frame(height: 240).clipShape(RoundedRectangle(cornerRadius: 18))
                    #endif
                    Text("Наведите камеру на QR-код на экране Mac. Дождитесь полного цикла.")
                    Button("Остановить приём") { model.stop("Приём остановлен") }.buttonStyle(.bordered)
                } else {
                    form.disabled(!model.ready)
                    Button {
                        focused = false
                        if model.ledger == Ledger() { model.start() } else { confirming = true }
                    } label: {
                        Label("Принять с компьютера", systemImage: "qrcode.viewfinder").frame(maxWidth: .infinity, minHeight: 30)
                    }.buttonStyle(.bordered).disabled(!model.ready)
                }
                if !model.message.isEmpty {
                    Text(model.message).font(.headline).foregroundStyle(model.message == "Ввод не принят" ? Color.red : purple)
                }
                Picker("Записи", selection: $model.showLog) {
                    Text("История запросов").tag(false)
                    Text("Журнал").tag(true)
                }.pickerStyle(.segmented).labelsHidden()
                let lines = model.showLog ? model.ledger.log : model.ledger.history
                if lines.isEmpty {
                    Text(model.showLog ? "Журнал пуст" : "История пуста").foregroundStyle(.secondary).padding(.vertical, 10)
                }
                LazyVStack(alignment: .leading, spacing: 10) {
                    ForEach(lines.indices.reversed(), id: \.self) { i in
                        Text(lines[i]).font(.callout).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                        Divider()
                    }
                }
            }.padding(16)
        }
        .tint(purple)
        .scrollDismissesKeyboard(.interactively)
        .alert("Заменить данные телефона?", isPresented: $confirming) {
            Button("Отмена", role: .cancel) {}
            Button("Принять", role: .destructive) { model.start() }
        } message: { Text("После полного приёма история и журнал будут заменены записями с Mac.") }
        .alert("Очистить историю?", isPresented: $clearing) {
            Button("Отмена", role: .cancel) {}
            Button("Очистить", role: .destructive) { model.clear() }
        } message: { Text("Журнал останется на устройстве.") }
    }

    private var form: some View {
        VStack(spacing: 12) {
            HStack {
                field("Сотрудник", "Необязательно", $model.draft.employee)
                field("Марка", "С245", $model.draft.steel)
            }
            HStack {
                field("Тонны", "2", $model.draft.tons)
                    #if os(iOS)
                    .keyboardType(.decimalPad)
                    #endif
                field("Резка", "да / нет", $model.draft.cutting)
            }
            HStack {
                Button { focused = false; model.calculate() } label: {
                    Text("Рассчитать").frame(maxWidth: .infinity, minHeight: 30)
                }.buttonStyle(.borderedProminent)
                Button { focused = false; clearing = true } label: {
                    Text("Очистить").frame(maxWidth: .infinity, minHeight: 30)
                }.buttonStyle(.bordered)
            }
        }.padding(14).background(purple.opacity(0.07), in: RoundedRectangle(cornerRadius: 18))
    }

    private func field(_ label: String, _ hint: String, _ text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.subheadline.weight(.medium))
            TextField(hint, text: text).focused($focused).textFieldStyle(.roundedBorder)
                .autocorrectionDisabled().accessibilityLabel(label)
                #if os(iOS)
                .textInputAutocapitalization(.never)
                #endif
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
