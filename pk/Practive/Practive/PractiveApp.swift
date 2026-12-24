import SwiftUI

@main
struct PractiveApp: App {
    var body: some Scene {
        Window("Пролёт", id: "orders") {
            ContentView()
        }
        .defaultSize(width: 820, height: 630)
        .windowResizability(.contentMinSize)
    }
}
