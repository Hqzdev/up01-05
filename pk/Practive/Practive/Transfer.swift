import SwiftUI
import zlib

private struct Snapshot: Encodable {
    let history: [String]
    let log: [String]

    func packet() throws -> Data? {
        let raw = try JSONEncoder().encode(self)
        guard raw.count <= 1_048_576 else { return nil }
        var packed = [UInt8](repeating: 0, count: 1740)
        var size = uLong(packed.count)
        let result = raw.withUnsafeBytes { bytes in
            compress2(&packed, &size, bytes.bindMemory(to: Bytef.self).baseAddress,
                      uLong(raw.count), Z_BEST_COMPRESSION)
        }
        guard result == Z_OK else { return nil }
        return Data(("P05Z|" + Data(packed.prefix(Int(size))).base64EncodedString()).utf8)
    }
}
import CoreImage.CIFilterBuiltins

struct Transfer: Identifiable {
    let id = UUID()
    let lines: [String]
    let countHistory: Int
    let single: CGImage?

    init(records: Records) throws {
        let history = try records.load()
        countHistory = history.count
        let log = try records.logLines()
        lines = history + log
        single = try Snapshot(history: history, log: log).packet().flatMap(Self.render)
    }

    func label(_ index: Int) -> String {
        if index == 0 { return "Начало · частей: \(lines.count)" }
        if index > lines.count { return "Конец" }
        return "Кусок \(index) из \(lines.count)"
    }

    func code(_ index: Int) -> CGImage? {
        var fields = ["P05", id.uuidString, String(lines.count), String(countHistory), String(index)]
        if index > 0 && index <= lines.count { fields.append(lines[index-1]) }
        return Self.render(Data(fields.joined(separator: "|").utf8))
    }

    nonisolated private static func render(_ data: Data) -> CGImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = data
        filter.correctionLevel = "M"
        guard let raw = filter.outputImage else { return nil }
        let output = raw.transformed(by: CGAffineTransform(scaleX: 16, y: 16))
        return CIContext().createCGImage(output, from: output.extent)
    }
}

struct FrameView: View {
    let transfer: Transfer
    let index: Int
    let compact: Bool
    var body: some View {
        VStack(spacing: 12) {
            Text("Передача на телефон").font(.title2.bold())
            if let image = compact ? transfer.single : transfer.code(index) {
                Image(decorative: image, scale: 1).interpolation(.none).resizable()
                    .frame(width: 330, height: 330).padding(32).background(.white)
                if compact {
                    Text("История: \(transfer.countHistory) · Журнал: \(transfer.lines.count - transfer.countHistory)")
                    Text("В приложении на телефоне нажмите «Принять с компьютера»").font(.callout)
                } else {
                    Text(transfer.label(index)).font(.title3.monospacedDigit().bold())
                }
            } else {
                Text("Запись слишком велика для QR-кода")
            }
        }
    }
}

struct TransferView: View {
    let transfer: Transfer
    @State private var index = 0
    @State private var legacy = false
    private var compact: Bool { transfer.single != nil && !legacy }
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(spacing: 14) {
            if transfer.single == nil {
                Text("Данные не помещаются в один QR-код. Передаём по частям.")
            }
            FrameView(transfer: transfer, index: index, compact: compact)
            if transfer.single != nil {
                Button(legacy ? "Показать один QR-код" : "Передать по частям для старой версии") {
                    index = 0
                    legacy.toggle()
                }
            }
            Button("Остановить передачу") { dismiss() }.keyboardShortcut(.cancelAction)
        }.padding(20).task(id: compact) {
            guard !compact else { return }
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(2)) } catch { return }
                index = (index + 1) % (transfer.lines.count + 2)
            }
        }
    }
}
