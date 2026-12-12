import XCTest
@testable import BiblatexAPA

/// Smoke tests for the parser and the shared utilities.
///
/// `Package.swift` declared this test target long before the directory existed,
/// so the package could not be built or tested on its own (#2). These cover the
/// entry points that the consuming projects rely on, so a change here has
/// something to run against besides its consumers.
final class BibParserTests: XCTestCase {

    private let sample = """
    % A comment line
    @ARTICLE{cheng_psychometrika_2025,
      AUTHOR = {Cheng, Che and Doe, Jane},
      TITLE = {A {Bayesian} model: {IRT} revisited},
      JOURNALTITLE = {Psychometrika},
      DATE = {2025-03},
      DOI = {10.1000/example},
    }

    @REPORT{who_report_2020,
      AUTHOR = {{World Health Organization}},
      TITLE = {Annual report},
      DATE = {2020},
    }
    """

    func testParsesEntryTypesAndKeysInFileOrder() {
        let file = BibParser.parse(content: sample)
        XCTAssertEqual(file.entries.map(\.key), ["cheng_psychometrika_2025", "who_report_2020"])
        XCTAssertEqual(file.entries.map(\.normalizedType), ["ARTICLE", "REPORT"])
    }

    func testFieldAccessorsReadTheParsedValues() throws {
        let file = BibParser.parse(content: sample)
        let article = try XCTUnwrap(file.entry(forKey: "cheng_psychometrika_2025"))
        XCTAssertEqual(article.authors, "Cheng, Che and Doe, Jane")
        XCTAssertEqual(article.date, "2025-03")
        XCTAssertEqual(article.doi, "10.1000/example")
    }

    /// Braces inside a value protect capitalisation in biblatex; the parser must
    /// keep them and must not end the field at the first closing brace.
    func testNestedBracesInAValueArePreserved() throws {
        let file = BibParser.parse(content: sample)
        let article = try XCTUnwrap(file.entry(forKey: "cheng_psychometrika_2025"))
        XCTAssertEqual(article.title, "A {Bayesian} model: {IRT} revisited")
        let report = try XCTUnwrap(file.entry(forKey: "who_report_2020"))
        XCTAssertEqual(report.authors, "{World Health Organization}")
    }

    func testFieldOrderIsPreserved() throws {
        let file = BibParser.parse(content: sample)
        let article = try XCTUnwrap(file.entry(forKey: "cheng_psychometrika_2025"))
        XCTAssertEqual(article.fields.keys.map { $0.uppercased() },
                       ["AUTHOR", "TITLE", "JOURNALTITLE", "DATE", "DOI"])
    }

    func testCommentLinesAreCollectedAndNotParsedAsEntries() {
        let file = BibParser.parse(content: sample)
        XCTAssertEqual(file.comments, ["% A comment line"])
        XCTAssertEqual(file.entries.count, 2)
    }

    func testLineNumbersAreOneBased() throws {
        let file = BibParser.parse(content: sample)
        XCTAssertEqual(file.entries.first?.lineNumber, 2)
    }

    func testEntriesByTypeAndUnknownKey() {
        let file = BibParser.parse(content: sample)
        XCTAssertEqual(file.articleEntries.map(\.key), ["cheng_psychometrika_2025"])
        XCTAssertEqual(file.reportEntries.map(\.key), ["who_report_2020"])
        XCTAssertNil(file.entry(forKey: "no_such_key"))
    }

    func testEmptyContentHasNoEntries() {
        XCTAssertTrue(BibParser.parse(content: "").entries.isEmpty)
    }

    // MARK: - OrderedDict

    func testOrderedDictKeepsInsertionOrderAndUpdatesInPlace() {
        var dict = OrderedDict()
        dict["title"] = "A"
        dict["date"] = "2020"
        dict["title"] = "B"
        XCTAssertEqual(dict.keys, ["title", "date"])
        XCTAssertEqual(dict["title"], "B")
        XCTAssertEqual(dict.count, 2)

        dict["title"] = nil
        XCTAssertEqual(dict.keys, ["date"])
        XCTAssertNil(dict["title"])
    }

    func testOrderedDictLookupIgnoresFieldNameCase() {
        var dict = OrderedDict()
        dict["Title"] = "A"
        XCTAssertEqual(dict.caseInsensitiveValue(forKey: "TITLE"), "A")
        XCTAssertEqual(dict.caseInsensitiveValue(forKey: "title"), "A")
        XCTAssertNil(dict.caseInsensitiveValue(forKey: "date"))
    }

    // MARK: - APAUtilities

    func testNormalizeDate() {
        XCTAssertEqual(APAUtilities.normalizeDate("2019"), "2019")
        XCTAssertEqual(APAUtilities.normalizeDate("2019-03-15"), "2019-03-15")
        // An unknown day or month is written as -00 by Zotero and dropped here
        XCTAssertEqual(APAUtilities.normalizeDate("2019-02-00"), "2019-02")
        XCTAssertEqual(APAUtilities.normalizeDate("2019-00-00"), "2019")
        XCTAssertEqual(APAUtilities.normalizeDate("Spring 2020"), "2020-21")
        XCTAssertEqual(APAUtilities.normalizeDate("2020-03-15/2020-03-20"), "2020-03-15/2020-03-20")
        XCTAssertEqual(APAUtilities.normalizeDate("2015/"), "2015/")
        XCTAssertEqual(APAUtilities.normalizeDate("  "), "")
    }

    func testSplitTitle() {
        let split = APAUtilities.splitTitle("Item response theory: A modern approach")
        XCTAssertEqual(split.main, "Item response theory")
        XCTAssertEqual(split.subtitle, "A modern approach")

        let reply = APAUtilities.splitTitle("Re: Something else")
        XCTAssertEqual(reply.main, "Re: Something else")
        XCTAssertNil(reply.subtitle)

        let plain = APAUtilities.splitTitle("No subtitle here")
        XCTAssertEqual(plain.main, "No subtitle here")
        XCTAssertNil(plain.subtitle)
    }
}
