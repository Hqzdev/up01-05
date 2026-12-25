import SwiftUI

struct ContentView: View {
    @State private var order = Order()
    @State private var history: [String] = []
    @State private var result: String?
    @State private var failure = false
    @State private var confirmClear = false
    @State private var transfer: Transfer?
    private let records = Records()
    private let accent = Color(red: 0.42, green: 0.23, blue: 0.78)

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 14) {
                if let url = Bundle.main.url(forResource: "Steel", withExtension: "png"),
                   let icon = NSImage(contentsOf: url) {
                    Image(nsImage: icon).resizable().frame(width: 64, height: 64)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text("Заказ в производство").font(.largeTitle.bold())
                    Text("Завод металлоконструкций «Пролёт»").foregroundStyle(.secondary)
                    Text("Цеху металлоконструкций нужен заказ в производство: марка стали, тонны и нужна ли резка").font(.callout).fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                Button { NSWorkspace.shared.open(records.directory) } label: {
                    Label("Файлы данных", systemImage: "folder")
                }
            }
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .bottom, spacing: 16) {
                    VStack(alignment: .leading) {
                        Text("Сотрудник")
                        TextField("Имя необязательно", text: $order.employee)
                    }
                    VStack(alignment: .leading) {
                        Text("Марка")
                        Picker("Марка", selection: $order.steel) {
                            ForEach(Steel.allCases, id: \.self) { steel in
                                Text(steel.rawValue).tag(steel)
                            }
                        }.labelsHidden().frame(width: 168)
                    }
                    VStack(alignment: .leading) {
                        Text("Тонны")
                        TextField("Например, 2", text: $order.tons)
                    }.frame(width: 130)
                    VStack(alignment: .leading) {
                        Text("Резка")
                        Picker("Резка", selection: $order.cutting) {
                            Text("Нет").tag(false)
                            Text("Да").tag(true)
                        }.labelsHidden().pickerStyle(.segmented).frame(width: 110)
                    }
                }.controlSize(.large).textFieldStyle(.roundedBorder)
                HStack {
                    Text(order.steel.price.formatted(.number.locale(Locale(identifier: "ru_RU"))) + " ₽/т")
                    Text("·")
                    Text(order.cutting ? "Резка +6 000 ₽ за заказ" : "Без резки")
                }.foregroundStyle(.secondary)
                Divider()
                HStack {
                    Button("Рассчитать") { calculate() }
                        .keyboardShortcut(.defaultAction).buttonStyle(.borderedProminent)
                        .controlSize(.large).tint(accent)
                    Spacer()
                    if let result {
                        Text(result).font(.headline).textSelection(.enabled)
                            .foregroundStyle(order.amount == nil ? Color.red : Color.primary)
                    }
                }
            }
            .padding(20)
            .background(.background, in: RoundedRectangle(cornerRadius: 15))
            .onChange(of: order) { _ in result = nil }
            HStack {
                Text("История запросов").font(.title2.bold())
                Text(String(history.count)).foregroundStyle(.secondary).monospacedDigit()
                Spacer()
                Button("Передать на телефон") {
                    do { transfer = try Transfer(records: records) }
                    catch { failure = true }
                }
                Button("Очистить", role: .destructive) { confirmClear = true }
                    .disabled(history.isEmpty)
            }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(history.indices.reversed(), id: \.self) { index in
                        Text(history[index]).textSelection(.enabled).padding(14)
                        Divider()
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
            .overlay {
                if history.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "clock.arrow.circlepath").font(.title)
                        Text("История пуста").font(.headline)
                    }.foregroundStyle(.secondary)
                }
            }
            .background(.background, in: RoundedRectangle(cornerRadius: 15))
        }
        .padding(26).frame(minWidth: 740, minHeight: 545)
        .sheet(item: $transfer) { TransferView(transfer: $0) }
        .onAppear { refresh() }
        .alert("Очистить историю?", isPresented: $confirmClear) {
            Button("Отмена", role: .cancel) {}
            Button("Очистить", role: .destructive) {
                refresh { try records.clear() }
                result = nil
            }
        } message: { Text("Все заказы исчезнут из списка. Записи журнала сохранятся.") }
        .alert("Проверьте доступ к файлам истории и журнала", isPresented: $failure) {
            Button("Закрыть", role: .cancel) {}
        }
    }

    private func calculate() {
        refresh { try records.submit(order) }
        if !failure {
            result = order.amount.map { "Заказ в производство: " + $0.description } ?? "Ввод не принят"
        }
    }

    private func refresh(_ operation: () throws -> Void = {}) {
        do {
            try operation()
            history = try records.load()
        } catch {
            result = nil
            failure = true
        }
    }
}
