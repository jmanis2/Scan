import AppKit
import PDFKit
import XCTest
@testable import Scan

final class PDFProtectionTests: XCTestCase {
    func testAProtectedPDFNeedsThePasswordToOpen() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("PDFProtectionTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("scan.pdf")
        let image = NSImage(size: NSSize(width: 100, height: 140), flipped: false) { rect in NSColor.white.setFill(); rect.fill(); return true }
        let document = PDFDocument()
        document.insert(try XCTUnwrap(PDFPage(image: image)), at: 0)
        XCTAssertTrue(document.write(to: url))

        try PDFProtection.encrypt(url, password: "geheim")

        let protected = try XCTUnwrap(PDFDocument(url: url))
        XCTAssertTrue(protected.isEncrypted)
        XCTAssertTrue(protected.isLocked)
        XCTAssertFalse(protected.unlock(withPassword: "wrong"))
        XCTAssertTrue(protected.unlock(withPassword: "geheim"))
        XCTAssertEqual(protected.pageCount, 1)
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: folder.path), ["scan.pdf"], "no temporary file is left behind")
    }

    func testProfilesSavedBeforeThePasswordOptionDecodeUnprotected() throws {
        let settings = try JSONDecoder().decode(ExportSettings.self, from: Data(#"{"outputFormat":"PDF"}"#.utf8))
        XCTAssertFalse(settings.protectsPDFWithPassword)
    }
}
