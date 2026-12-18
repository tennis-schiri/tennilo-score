// TENNILO Score · Apple Watch
import SwiftUI

@main struct TENNILOScoreWatchApp: App {
    @StateObject private var connectivity = DemoConnectivity()

    var body: some Scene {
        WindowGroup {
            ScoreStartupContainer {
                WatchContentView()
                    .environmentObject(connectivity)
                    .task { connectivity.start() }
            }
        }
    }
}
