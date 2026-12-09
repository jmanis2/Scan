import XCTest
@testable import Scan

@MainActor
final class FilingTests: XCTestCase {
    private let date = FilenameRecipe.exampleDate
    private let naming = FilenameRecipe.exampleNaming

    func testSubfolderLevelsUseTheDocumentTokens() {
        var export = ExportSettings(); export.subfolderTemplate = "{sender}/{year}"
        XCTAssertEqual(ScanOutputWriter.renderSubfolder(export, date: date, naming: naming), ["Stadtwerke", "2026"])
        export.subfolderTemplate = ""
        XCTAssertEqual(ScanOutputWriter.renderSubfolder(export, date: date, naming: naming), [])
    }

    func testALevelWithOnlyEmptyTokensGoesToUnsorted() {
        var export = ExportSettings(); export.subfolderTemplate = "Letters/{person}"
        XCTAssertEqual(ScanOutputWriter.renderSubfolder(export, date: date, naming: naming), ["Letters", ScanOutputWriter.unsortedFolderName])
        XCTAssertEqual(ScanOutputWriter.renderSubfolder(export, date: date, naming: DocumentNaming()), ["Letters", ScanOutputWriter.unsortedFolderName])
    }

    func testTagsSkipEmptyTokensAndKeepTheDocumentsSpelling() {
        var export = ExportSettings(); export.finderTagsTemplate = "{type}, {person}, Scanned, {type}"; export.filenameStyle = .lowercaseHyphens
        XCTAssertEqual(ScanOutputWriter.renderTags(export, date: date, naming: naming), ["Rechnung", "Scanned"])
    }

    func testYearTokenFallsBackToTheScanDate() {
        var export = ExportSettings(); export.subfolderTemplate = "{year}"
        let scanDate = DateComponents(calendar: Calendar(identifier: .gregorian), year: 2031, month: 1, day: 2, hour: 12).date!
        XCTAssertEqual(ScanOutputWriter.renderSubfolder(export, date: scanDate, naming: DocumentNaming()), ["2031"])
        XCTAssertEqual(ScanOutputWriter.renderSubfolder(export, date: scanDate, naming: naming), ["2026"], "the document's own year wins")
    }

    func testFilingTemplatesMakeTheDocumentBeRead() {
        var export = ExportSettings(); export.filenameTemplate = "{date}"; export.finderTagsTemplate = "{sender}"
        XCTAssertTrue(ScanOutputWriter.analysisTokens.contains(where: export.tokenTemplates.contains))
    }
}
