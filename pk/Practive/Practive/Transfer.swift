import SwiftUI
import CoreImage.CIFilterBuiltins

struct Transfer: Identifiable {
    let id = UUID()
    let lines: [String]
    let countHistory: Int

    init(records: Records) throws {
        let history = try records.load()
        countHistory = history.count
        lines = history + (try records.logLines())
    }

    func label(_ index: Int) -> String {
        if index == 0 { return "Начало · частей: \(lines.count)" }
        if index > lines.count { return "Конец" }
        return "Кусок \(index) из \(lines.count)"
    }

    func code(_ index: Int) -> CGImage? {
        var fields = ["P05", id.uuidString, String(lines.count), String(countHistory), String(index)]
        if index > 0 && index <= lines.count { fields.append(lines[index-1]) }
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(fields.joined(separator: "|").utf8)
        filter.correctionLevel = "M"
        guard let raw = filter.outputImage else { return nil }
        let output = raw.transformed(by: CGAffineTransform(scaleX: 16, y: 16))
        return CIContext().createCGImage(output, from: output.extent)
    }
}

struct FrameView: View {
    let transfer: Transfer
    let index: Int
    var body: some View {
        VStack(spacing: 12) {
            Text("Передача на телефон").font(.title2.bold())
            if let image = transfer.code(index) {
                Image(decorative: image, scale: 1).interpolation(.none).resizable()
                    .frame(width: 330, height: 330).padding(32).background(.white)
                Text(transfer.label(index)).font(.title3.monospacedDigit().bold())
            } else {
                Text("Запись слишком велика для QR-кода")
            }
        }
    }
}

struct TransferView: View {
    let transfer: Transfer
    @State private var index = 0
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(spacing: 14) {
            FrameView(transfer: transfer, index: index)
            Button("Остановить передачу") { dismiss() }.keyboardShortcut(.cancelAction)
        }.padding(20).task {
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(2)) } catch { return }
                index = (index + 1) % (transfer.lines.count + 2)
            }
        }
    }
}
