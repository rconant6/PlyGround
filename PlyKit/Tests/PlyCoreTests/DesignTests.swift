// Step P8's tests.
import Foundation
import Testing
@testable import PlyCore

@Suite("Design") struct DesignTests {
	// MARK: a new design

	@Test func newDesignIsWorstedSeed() {
		let d = Design()
		#expect(d.spec == .standard)
		#expect(d.chart == .seed)
	}

	@Test func newDesignDerives() throws {
		// worsted 18/24: 20 cm → 36 sts, − 6 = 30, ÷ 2 = 15 repeats → 36; 150 cm → 360 rows.
		let derived = Design().derive()
		let plan = try derived.plan.get()
		#expect(plan.castOn == 36)
		#expect(plan.totalRows == 360)
		#expect(derived.issues.isEmpty)
		#expect(derived.pattern.first == "Cast on 36 sts.")
		#expect(derived.pattern.last == "Bind off all sts knitwise.")
	}

	@Test func aBadSpecDerivesAFailureButStillChecksTheChart() throws {
		var d = Design()
		d.spec.gauge.stitchesPer10cm = 0
		try d.chart.set(col: 0, row: 0, to: .yo)
		let derived = d.derive()
		#expect(derived.plan == .failure(.invalidGauge))
		#expect(derived.pattern.isEmpty)
		#expect(derived.issues == [ChartIssue(row: 0, kind: .unbalanced, delta: 1)])
	}

	@Test func designsAreValues() throws {
		// Undo keeps the old Design; a copy must not see later edits.
		let before = Design()
		var after = before
		try after.chart.set(col: 0, row: 0, to: .purl)
		after.spec.widthCm = 30
		#expect(before == Design())
		#expect(after != before)
	}

	// MARK: the .plyknit file

	func edited() throws -> Design {
		var d = Design()
		d.spec.yarn = Yarn(weight: .bulky, metersPerSkein: 120)
		d.spec.gauge = YarnWeight.bulky.typicalGauge
		try d.chart.resize(width: 4, height: 2)
		try d.chart.set(col: 2, row: 1, to: .ssk)
		return d
	}

	@Test func fileRoundTrip() throws {
		let d = try edited()
		let back = try Design(fileData: d.fileData())
		#expect(back == d)
		#expect(back.derive() == d.derive())
	}

	@Test func fileBytesAreStable() throws {
		let d = try edited()
		#expect(try d.fileData() == d.fileData())
		#expect(try Design(fileData: d.fileData()).fileData() == d.fileData())
	}

	@Test func fileCarriesItsVersion() throws {
		let object = try JSONSerialization.jsonObject(with: Design().fileData()) as? [String: Any]
		#expect(object?["version"] as? Int == Design.fileVersion)
		#expect(Design.fileVersion == 1)
	}

	/// The documented format, written by hand: if this stops opening, the format changed.
	static let handWritten = """
	{
	  "chart" : { "cells" : [ "knit", "purl", "purl", "knit" ], "height" : 2, "width" : 2 },
	  "spec" : {
	    "borderRidges" : 3, "edgeStitches" : 3, "lengthCm" : 150, "widthCm" : 20,
	    "gauge" : { "rowsPer10cm" : 24, "stitchesPer10cm" : 18 },
	    "yarn" : { "metersPerSkein" : 200, "weight" : "worsted" }
	  },
	  "version" : 1
	}
	"""

	@Test func theDocumentedFormatOpens() throws {
		#expect(try Design(fileData: Data(Self.handWritten.utf8)) == Design())
	}

	func handWritten(_ change: (inout [String: Any]) -> Void) throws -> Data {
		var object = try JSONSerialization.jsonObject(with: Data(Self.handWritten.utf8)) as! [String: Any]
		change(&object)
		return try JSONSerialization.data(withJSONObject: object)
	}

	@Test func garbageIsUnreadable() {
		#expect(throws: DesignError.unreadable) { try Design(fileData: Data("garbage".utf8)) }
		#expect(throws: DesignError.unreadable) { try Design(fileData: Data()) }
	}

	@Test func aNewerVersionIsRefused() throws {
		let data = try handWritten { $0["version"] = 2 }
		#expect(throws: DesignError.unsupportedVersion(2)) { try Design(fileData: data) }
	}

	@Test func unknownKeysAreIgnored() throws {
		// Forward compatibility: a later field doesn't stop an older app from opening the file.
		let data = try handWritten { $0["colour"] = 3 }
		#expect(try Design(fileData: data) == Design())
	}

	@Test func aFileWithABadGaugeIsRefused() throws {
		let data = try handWritten {
			var spec = $0["spec"] as! [String: Any]
			spec["gauge"] = ["rowsPer10cm": 24, "stitchesPer10cm": 0]
			$0["spec"] = spec
		}
		#expect(throws: DesignError.invalidGauge) { try Design(fileData: data) }
	}

	@Test func aFileWithTheWrongCellCountIsRefused() throws {
		let data = try handWritten {
			$0["chart"] = ["cells": ["knit", "purl", "purl"], "height": 2, "width": 2]
		}
		#expect(throws: DesignError.invalidSize) { try Design(fileData: data) }
	}

	@Test func aMissingFieldIsUnreadable() throws {
		let data = try handWritten { $0["spec"] = nil }
		#expect(throws: DesignError.unreadable) { try Design(fileData: data) }
	}
}
