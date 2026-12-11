// Step P8's tests.
import Foundation
import Testing
@testable import PlyCore

#if M2_G
// M2 (G4): file version 2 (materials + template + chart), and v1 files migrated on read.
@Suite("Design") struct DesignTests {
	// MARK: a new design

	@Test func newDesignIsAWorstedSeedScarf() {
		let d = Design()
		#expect(d.materials == .standard)
		#expect(d.template == .scarf(spec: .standard))
		#expect(d.chart == .seed)
	}

	@Test func newDesignDerivesAsInM1() throws {
		// worsted 18/24: 20 cm → 36 sts, − 6 = 30, ÷ 2 = 15 repeats → 36; 150 cm → 360 rows.
		let derived = Design().derive()
		guard case .scarf(let plan) = try derived.plan.get() else {
			Issue.record("a scarf design should derive a scarf plan")
			return
		}
		#expect(plan.castOn == 36)
		#expect(plan.totalRows == 360)
		#expect(derived.issues.isEmpty)
		#expect(derived.pattern.first == "Cast on 36 sts.")
		#expect(derived.pattern.last == "Bind off all sts knitwise.")
	}

	@Test func badMaterialsDeriveAFailureButStillCheckTheChart() throws {
		var d = Design()
		d.materials.gauge.stitchesPer10cm = 0
		try d.chart.set(col: 0, row: 0, to: .yo)
		let derived = d.derive()
		#expect(derived.plan == .failure(.invalidGauge))
		#expect(derived.pattern.isEmpty)
		#expect(derived.issues == [ChartIssue(row: 0, kind: .unbalanced, delta: 1)])
	}

	@Test func designsAreValues() throws {
		let before = Design()
		var after = before
		try after.chart.set(col: 0, row: 0, to: .purl)
		after.template = .scarf(spec: ScarfSpec(widthCm: 30))
		#expect(before == Design())
		#expect(after != before)
	}

	@Test func validateCoversAllThreeParts() throws {
		var d = Design()
		d.materials.yarn.metersPerSkein = 0
		#expect(throws: DesignError.invalidYarn) { try d.validate() }
		d = Design()
		d.template = .scarf(spec: ScarfSpec(widthCm: 1))
		#expect(throws: DesignError.invalidSize) { try d.validate() }
	}

	// MARK: the .plyknit file, version 2

	func edited() throws -> Design {
		var d = Design()
		d.materials = Materials(gauge: YarnWeight.bulky.typicalGauge, yarn: Yarn(weight: .bulky, metersPerSkein: 120))
		d.template = .scarf(spec: ScarfSpec(widthCm: 25, lengthCm: 180, edgeStitches: 4, borderRidges: 2))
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

	@Test(arguments: Template.Kind.allCases)
	func everyTemplateRoundTrips(kind: Template.Kind) throws {
		var d = Design()
		d.template = .standard(kind)
		#expect(try Design(fileData: d.fileData()) == d)
	}

	@Test func fileBytesAreStable() throws {
		let d = try edited()
		#expect(try d.fileData() == d.fileData())
		#expect(try Design(fileData: d.fileData()).fileData() == d.fileData())
	}

	@Test func fileIsVersion2() throws {
		let object = try JSONSerialization.jsonObject(with: Design().fileData()) as? [String: Any]
		#expect(object?["version"] as? Int == 2)
		#expect(Design.fileVersion == 2)
	}

	@Test func templateSavesAsItsCaseAndLabel() throws {
		// Synthesized Codable for `case scarf(spec: ScarfSpec)` gives {"scarf": {"spec": {...}}}.
		let text = try String(decoding: edited().fileData(), as: UTF8.self)
		#expect(text.contains("\"template\" : {\n    \"scarf\" : {\n      \"spec\" : {"))
	}

	/// Version 2 written by hand: if this stops opening, the format changed.
	static let handWritten = """
	{
	  "chart" : { "cells" : [ "knit", "purl", "purl", "knit" ], "height" : 2, "width" : 2 },
	  "materials" : {
	    "gauge" : { "rowsPer10cm" : 24, "stitchesPer10cm" : 18 },
	    "yarn" : { "metersPerSkein" : 200, "weight" : "worsted" }
	  },
	  "template" : {
	    "scarf" : { "spec" : { "borderRidges" : 3, "edgeStitches" : 3, "lengthCm" : 150, "widthCm" : 20 } }
	  },
	  "version" : 2
	}
	"""

	/// Version 1 exactly as M1 wrote it: the scarf spec still holds the gauge and yarn.
	static let version1 = """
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

	func edit(_ json: String, _ change: (inout [String: Any]) -> Void) throws -> Data {
		var object = try JSONSerialization.jsonObject(with: Data(json.utf8)) as! [String: Any]
		change(&object)
		return try JSONSerialization.data(withJSONObject: object)
	}

	// MARK: migrating version 1

	@Test func aVersion1FileOpensAsAScarf() throws {
		#expect(try Design(fileData: Data(Self.version1.utf8)) == Design())
	}

	@Test func version1KeepsItsSizesGaugeAndYarn() throws {
		let data = try edit(Self.version1) {
			$0["spec"] = [
				"borderRidges": 5, "edgeStitches": 4, "lengthCm": 120, "widthCm": 25,
				"gauge": ["rowsPer10cm": 30, "stitchesPer10cm": 22],
				"yarn": ["metersPerSkein": 150, "weight": "dk"],
			]
		}
		let d = try Design(fileData: data)
		#expect(d.materials == Materials(
			gauge: Gauge(stitchesPer10cm: 22, rowsPer10cm: 30),
			yarn: Yarn(weight: .dk, metersPerSkein: 150)))
		#expect(d.template == .scarf(spec: ScarfSpec(widthCm: 25, lengthCm: 120, edgeStitches: 4, borderRidges: 5)))
	}

	@Test func aMigratedFileSavesAsVersion2() throws {
		let migrated = try Design(fileData: Data(Self.version1.utf8))
		let object = try JSONSerialization.jsonObject(with: migrated.fileData()) as? [String: Any]
		#expect(object?["version"] as? Int == 2)
		#expect(object?["spec"] == nil)
		#expect(object?["template"] != nil)
	}

	@Test func aVersion1FileIsStillValidated() throws {
		let data = try edit(Self.version1) {
			var spec = $0["spec"] as! [String: Any]
			spec["gauge"] = ["rowsPer10cm": 24, "stitchesPer10cm": 0]
			$0["spec"] = spec
		}
		#expect(throws: DesignError.invalidGauge) { try Design(fileData: data) }
	}

	// MARK: refusing files

	@Test func garbageIsUnreadable() {
		#expect(throws: DesignError.unreadable) { try Design(fileData: Data("garbage".utf8)) }
		#expect(throws: DesignError.unreadable) { try Design(fileData: Data()) }
	}

	@Test func aNewerVersionIsRefused() throws {
		let data = try edit(Self.handWritten) { $0["version"] = 3 }
		#expect(throws: DesignError.unsupportedVersion(3)) { try Design(fileData: data) }
	}

	@Test func versionZeroIsUnreadable() throws {
		let data = try edit(Self.handWritten) { $0["version"] = 0 }
		#expect(throws: DesignError.unreadable) { try Design(fileData: data) }
	}

	@Test func unknownKeysAreIgnored() throws {
		let data = try edit(Self.handWritten) { $0["colour"] = 3 }
		#expect(try Design(fileData: data) == Design())
	}

	@Test func anUnknownTemplateIsUnreadable() throws {
		let data = try edit(Self.handWritten) { $0["template"] = ["mitten": ["spec": [:]]] }
		#expect(throws: DesignError.unreadable) { try Design(fileData: data) }
	}

	@Test func aFileWithTheWrongCellCountIsRefused() throws {
		let data = try edit(Self.handWritten) {
			$0["chart"] = ["cells": ["knit", "purl", "purl"], "height": 2, "width": 2]
		}
		#expect(throws: DesignError.invalidSize) { try Design(fileData: data) }
	}

	@Test func aMissingFieldIsUnreadable() throws {
		let data = try edit(Self.handWritten) { $0["materials"] = nil }
		#expect(throws: DesignError.unreadable) { try Design(fileData: data) }
	}
}
#else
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
#endif
