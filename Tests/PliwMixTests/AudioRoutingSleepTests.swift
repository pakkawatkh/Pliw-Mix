import XCTest
@testable import PliwMix

@MainActor
final class AudioRoutingSleepTests: XCTestCase {
    func testSuspendForSleepBlocksSyncAndFastUpdatesUntilResumed() {
        let engine = AudioRoutingEngine()
        let deviceManager = AudioDeviceManager()
        defer { deviceManager.stop() }

        XCTAssertFalse(engine.isSuspendedForSleep)
        XCTAssertTrue(engine.activeTapAppIDs.isEmpty)

        engine.suspendForSleep()
        XCTAssertTrue(engine.isSuspendedForSleep)
        XCTAssertTrue(engine.activeTapAppIDs.isEmpty)

        let fakeApp = AudioApp(
            id: "com.example.player",
            name: "Player",
            bundleID: "com.example.player",
            icon: nil,
            processObjectIDs: [999_999],
            isRunningOutput: true
        )
        let customSetting = AppAudioSetting(volume: 0.5, isMuted: false, outputDeviceUID: nil)

        // While suspended for sleep, sync and fastUpdateParameters must be no-ops
        engine.sync(
            apps: [fakeApp],
            settingsProvider: { _ in customSetting },
            deviceManager: deviceManager
        )
        XCTAssertTrue(engine.activeTapAppIDs.isEmpty)
        XCTAssertNil(engine.lastError)
        XCTAssertFalse(engine.fastUpdateParameters(appID: fakeApp.id, setting: customSetting))

        engine.resumeFromSleep()
        XCTAssertFalse(engine.isSuspendedForSleep)
    }
}
