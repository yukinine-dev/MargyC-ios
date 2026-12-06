import SwiftUI

@main
struct MargyCApp: App {
    @StateObject private var store = Store()
    @StateObject private var chat = ChatModel()

    var body: some Scene {
        WindowGroup {
            LockGate()
                .environmentObject(store)
                .environmentObject(chat)
        }
    }
}
