import Foundation
import Testing
@testable import GMR5XCore

@Suite("Live GMR5-X hardware round-trip",
       .enabled(if: ProcessInfo.processInfo.environment["MACGMR5X_LIVE_PORT"] != nil))
struct LiveHardwareTests {
    @Test("Write harmless RX-only CH 100, read back byte-for-byte, restore golden backup")
    func roundTripWriteVerifyRestore() async throws {
        let port = try #require(ProcessInfo.processInfo.environment["MACGMR5X_LIVE_PORT"])
        let goldenURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("LocalData/gmr5x-golden-2026-12-31.bin")
        let golden = try Data(contentsOf: goldenURL)

        let proto = THUV88Protocol(portPath: port)
        var cp = try THUV88MemoryMap.decode(golden, modelID: "UV3X")
        cp.channels[99] = GMR5XChannel(
            number: 100,
            name: "MACGMR5X TEST",
            rxFrequencyMHz: 146.5200,
            duplex: .off,
            power: .low,
            bandwidth: .wide,
            scanSkip: true
        )
        let patched = try THUV88MemoryMap.encode(cp, onto: golden)

        // 1. Write patched image
        try await proto.writeRawImage(patched)

        // 2. Read back and verify every changed byte (small pause while radio exits write mode)
        try await Task.sleep(for: .milliseconds(800))
        let (readBack, modelID) = try await proto.readRawImage()
        #expect(modelID.hasPrefix("UV3X"))
        let decoded = try THUV88MemoryMap.decode(readBack, modelID: modelID)
        #expect(decoded.populatedChannels.count == 84)
        #expect(decoded.channels[99].name == "MACGMR5X TEST")
        #expect(abs(decoded.channels[99].rxFrequencyMHz - 146.5200) < 0.0001)
        #expect(decoded.channels[99].duplex == .off)
        #expect(decoded.channels[99].scanSkip)
        // Protected calibration region must be untouched
        #expect(readBack[THUV88Protocol.protectedWriteRange] == golden[THUV88Protocol.protectedWriteRange])
        // Read-back must match patched image byte-for-byte except 0x1143 (radio firmware resets
        // that work-mode status byte when exiting write mode: observed 0x05 -> 0x01 on B1.93).
        let readDiffs = (0..<patched.count).filter { $0 != 0x1143 && readBack[$0] != patched[$0] }
        #expect(readDiffs.isEmpty)

        // 3. Restore exact golden image and verify every non-volatile byte
        try await Task.sleep(for: .milliseconds(800))
        try await proto.writeRawImage(golden)
        try await Task.sleep(for: .milliseconds(800))
        let (restored, _) = try await proto.readRawImage()
        let restoreDiffs = (0..<golden.count).filter { $0 != 0x1143 && restored[$0] != golden[$0] }
        #expect(restoreDiffs.isEmpty)
    }
}
