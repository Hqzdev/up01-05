import SwiftUI

@main
struct ProletPhoneApp: App {
    @StateObject private var model = PhoneModel()
    var body: some Scene {
        WindowGroup { PhoneView(model: model) }
    }
}
