import Foundation
import Testing
@testable import PropositionsKit

/// `propositions flow markers` (#191). Spec: openspec/specs/flow-markers/spec.md. Every flow and
/// manuscript here is invented.
struct FlowMarkersTests {
    /// Six positions under three ideas; K4.2 stands before K4.1, and K3.7 stands under K4.
    static let flow = [
        "# A ferry study: the flow",
        "# Section 1. Setting",
        "## K3 Why the timetable changed",
        "> point: The second ferry was withdrawn.",
        "- K3.4 | claim | The second ferry was withdrawn in March.",
        "- K3.5 | support | The harbour record gives the date.",
        "## K4 What was left",
        "> point: Two crossings were left.",
        "- K4.2 | claim | Two crossings remained.",
        "- K4.1 | example | The early crossing is one.",
        "- K3.7 | scope | This holds outside winter.",
        "## K5 What replaced it",
        "> point: A bus replaced the evening crossing.",
        "- K5.1 | claim | A bus replaced the evening crossing.",
    ]

    static let agreeing = [
        "\\documentclass{article}",
        "\\begin{document}",
        "\\section{Setting}",
        "% flow: K3.4",
        "The second ferry was withdrawn in March.",
        "",
        "  % flow: K3.5",
        "The harbour record gives the date.",
        "% a note of the author",
        "% flow: K4.2, K4.1",
        "Two crossings remained, one of them early.",
        "% flow: K3.7",
        "This holds outside winter.",
        "% flow: K5.1",
        "A bus replaced the evening crossing.",
        "% flow: end",
        "\\end{document}",
    ]

    /// Runs the command on the flow and on a manuscript of `files`, `main.tex` its main file.
    static func run(_ files: [String: [String]], _ more: [String] = [], tex: String = "main.tex", flow: [String] = flow) throws -> CommandResult {
        let box = try FlowBox()
        try box.lay(FlowCase.text(flow), version: 3)
        for (name, lines) in files {
            let url = box.url.appendingPathComponent(name)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try FlowCase.text(lines).write(to: url, atomically: true, encoding: .utf8)
        }
        let before = try box.names()
        let result = box.run(["markers", ".", "--tex", tex] + more)
        #expect(try box.names() == before, "the command wrote a file")
        return result
    }

    // spec-example: flow-markers / a manuscript whose markers are in order
    @Test func `Markers in order are no problem and the text outside the flow is listed`() throws {
        let result = try Self.run(["main.tex": Self.agreeing], ["--ideas", "K3-K5"])
        #expect(result == CommandResult(stdout: [
            "outside | main.tex:1-3 | \\documentclass{article}",
            "outside | main.tex:17-17 | \\end{document}",
            "flow markers: version 3, 5 marker(s) for 6 of 6 positions; 0 marker problem(s), 0 position(s) out of order, "
                + "0 without a marker in K3-K5, 2 run(s) of text outside the flow",
        ], exitCode: 0))
    }

    // spec-example: flow-markers / lines of a manuscript and how the command takes them
    @Test(arguments: [
        ("% flow: K3.4", FlowMarkers.Line.marker(["K3.4"])),
        ("   % flow: K3.4", .marker(["K3.4"])),
        ("% flow: K3.4  ", .marker(["K3.4"])),
        ("% flow: K4.1, K4.2", .marker(["K4.1", "K4.2"])),
        ("% flow: end", .end),
        ("%flow:K3.4", .malformed),
        ("% flow:K3.4", .malformed),
        ("% flow: K4.1,K4.2", .malformed),
        ("% flow: K4.1 K4.2", .malformed),
        ("% flow: K3b.4", .malformed),
        ("% flow:", .malformed),
        ("% flow: end of the section", .malformed),
        ("% flow：K3.4", .malformed),
        ("% flow ： K3.4", .malformed),
        ("% Flow: K3.4", .malformed),
        ("% FLOW: end", .malformed),
        ("% flow : K3.4", .malformed),
        ("% flow K3.4", .malformed),
        ("% flow K3.4, K3.5", .malformed),
        ("%% flow: K3.4", .malformed),
        ("%\u{00A0}flow: K3.4", .malformed),
        ("% the flow: a plan", .nothing),
        ("% flow of the argument", .nothing),
        ("% flow", .nothing),
        ("% flowchart: a figure", .nothing),
        ("% flowK3.4", .nothing),
        ("% text", .nothing),
        ("", .nothing),
        ("  \\section*{Results}", .section),
        ("\\appendix", .section),
        ("\\sectionmark{Results}", .text),
        ("The ferry. % flow: K3.4", .text),
    ])
    func `A line is of one kind`(line: String, kind: FlowMarkers.Line) {
        #expect(FlowMarkers.kind(line) == kind, "\(line)")
    }

    // spec-example: flow-markers / a manuscript with marker problems
    @Test func `Each marker problem, a position without a marker and each run outside are reported`() throws {
        let result = try Self.run(["main.tex": [
            "An abstract about ferries, which goes on",
            "",
            "for two lines.",
            "% flow: K3.4",
            "The second ferry was withdrawn.",
            "%flow: K3.5",
            "The harbour record gives the date.",
            "% flow: K4.2, K9.9",
            "Two crossings remained.",
            "\\section{Winter}",
            "Text under a heading.",
            "% flow: K3.4",
            "Said again.",
        ]], ["--ideas", "K3"])
        #expect(result == CommandResult(stdout: [
            "marker | main.tex:6 | of neither form: % flow: <position id>, <position id> or % flow: end",
            "marker | main.tex:8 | names K9.9, which FLOW.md lacks",
            "marker | main.tex:12 | names K3.4, which the marker at main.tex:4 names already",
            "no marker | K3.5",
            "outside | main.tex:1-3 | An abstract about ferries, which goes",
            "outside | main.tex:7-7 | The harbour record gives the date.",
            "outside | main.tex:10-11 | \\section{Winter}",
            "flow markers: version 3, 3 marker(s) for 2 of 6 positions; 3 marker problem(s), 0 position(s) out of order, "
                + "1 without a marker in K3, 3 run(s) of text outside the flow",
        ], exitCode: 1))
    }

    // spec-example: flow-markers / markers in the order of the files
    @Test func `Markers are read across included files in reading order`() throws {
        let files = [
            "main.tex": ["% flow: K3.4", "Text.", "\\input{parts/two}", "% flow: K5.1", "Text."],
            "parts/two.tex": ["% flow: K4.1", "Text.", "% flow: K4.2", "Text."],
        ]
        let result = try Self.run(files)
        #expect(result == CommandResult(stdout: [
            // K4.2 comes before K4.1 in FLOW.md, so K4.1 is the later of the two and is set aside.
            "order | K4.1 | parts/two.tex:1 | follows K3.4",
            "order | another choice of markers would set aside as few positions",
            "flow markers: version 3, 4 marker(s) for 4 of 6 positions; 0 marker problem(s), 1 position(s) out of order, "
                + "0 run(s) of text outside the flow",
        ], exitCode: 1))
    }

    @Test func `A marker inside a verbatim environment is printed text, and one in a comment environment is nothing`() throws {
        let result = try Self.run(["main.tex": [
            "% flow: K3.4", "Text.",
            "\\begin{verbatim}", "% flow: K3.5", "\\section{no heading}", "\\end{verbatim}", "Still the text of K3.4.",
            "% flow: end",
            "\\begin{comment}", "% flow: K4.2", "\\end{comment}",
        ]])
        #expect(result.stdout.count == 1)
        #expect(result.stdout.last?.hasPrefix("flow markers: version 3, 1 marker(s) for 1 of 6 positions; ") == true)
        #expect(result.exitCode == 0)
    }

    // spec-example: flow-markers / the fewest positions out of order
    @Test(arguments: [
        ([[1, 4], [2, 3], [5]], [1], true), ([[4], [5], [1, 2, 3]], [0, 1], false), ([[2, 1], [3]], [0], false),
        ([[1], [2], [3]], [], false), ([[2], [1]], [0], true), ([], [], false),
    ] as [([[Int]], [Int], Bool)])
    func `A marker is set aside as a whole and the positions are the fewest`(groups: [[Int]], aside: [Int], ambiguous: Bool) {
        let result = FlowMarkers.outOfOrder(groups)
        #expect(ambiguous == result.ambiguous)
        #expect(result.aside == aside)
    }

    /// Every order of one to six positions, cut into markers in every way, against a search through
    /// every choice of markers to keep.
    @Test func `The choice agrees with a search through every choice`() {
        func permutations(_ items: [Int]) -> [[Int]] {
            items.isEmpty ? [[]] : items.indices.flatMap { index -> [[Int]] in
                var rest = items
                let item = rest.remove(at: index)
                return permutations(rest).map { [item] + $0 }
            }
        }
        var wrong: [[[Int]]] = []
        for count in 1...6 {
            for order in permutations(Array(1...count)) {
                for cuts in 0..<(1 << (count - 1)) {
                    var groups: [[Int]] = [[order[0]]]
                    for index in 1..<max(count, 1) where count > 1 {
                        if cuts >> (index - 1) & 1 == 1 { groups.append([order[index]]) } else { groups[groups.count - 1].append(order[index]) }
                    }
                    var best = -1, kept: [Int] = [], choice: Set<Int> = [], ties = 0
                    for mask in 0..<(1 << groups.count) {
                        let picked = groups.indices.filter { mask >> $0 & 1 == 1 }
                        let ranks = picked.flatMap { groups[$0] }
                        guard zip(ranks, ranks.dropFirst()).allSatisfy({ $0 < $1 }) else { continue }
                        if ranks.count > best { ties = 0 }
                        if ranks.count == best { ties += 1 }
                        if ranks.count > best || (ranks.count == best && ranks.lexicographicallyPrecedes(kept)) {
                            best = ranks.count
                            kept = ranks
                            choice = Set(picked)
                        }
                    }
                    let result = FlowMarkers.outOfOrder(groups)
                    if Set(result.aside) != Set(groups.indices).subtracting(choice) || result.ambiguous != (ties > 0) { wrong.append(groups) }
                }
            }
        }
        #expect(wrong.isEmpty, "\(wrong.count) choices differ, the first \(wrong.first ?? [])")
    }

    @Test func `A marker that names its positions out of order is reported so`() throws {
        let result = try Self.run(["main.tex": ["% flow: K3.5, K3.4", "Text.", "% flow: K4.2", "Text."]])
        #expect(result.stdout.prefix(2) == [
            "order | K3.5 | main.tex:1 | follows none; its marker names its positions out of order",
            "order | K3.4 | main.tex:1 | follows K3.5; its marker names its positions out of order",
        ])
    }

    @Test func `A manuscript without a marker, and a file that is not read, are said`() throws {
        #expect(try Self.run(["main.tex": ["Text."]]) == CommandResult(stdout: ["flow markers: the manuscript holds no marker"], exitCode: 1))
        let result = try Self.run(["main.tex": ["% flow: K3.4", "Text.", "\\subfile{two}"]])
        #expect(result.exitCode == 1)
        #expect(result.stdout.first == "not read | main.tex:3 | \\subfile{two} names a file that this command does not read")
    }

    // spec-example: flow-markers / a file and lines that are not read
    @Test func `A file named without braces is reported, and lines TeX passes over hold no marker and no text`() throws {
        let result = try Self.run([
            "main.tex": [
                "% flow: K3.4", "Text.", "\\input parts/two",
                "\\iffalse", "% flow: K4.2", "\\fi",
                "\\end{document}", "% flow: K5.1",
            ],
            "parts/two.tex": ["% flow: K3.5", "Text."],
        ])
        #expect(result == CommandResult(stdout: [
            "not read | main.tex:3 | \\input{parts/two} names a file that this command does not read",
            "flow markers: version 3, 1 marker(s) for 1 of 6 positions; 0 marker problem(s), 0 position(s) out of order, "
                + "0 run(s) of text outside the flow, 1 place(s) not read",
        ], exitCode: 1))
    }

    @Test(arguments: [
        "\\InputIfFileExists{parts/two}{}{}", "\\subfileinclude{parts/two}", "\\inputfrom{parts}{two}", "\\subincludefrom{parts}{two}",
    ])
    func `Every command that names a file the tree lacks is reported`(command: String) throws {
        let result = try Self.run(["main.tex": ["% flow: K3.4", "Text.", command], "parts/two.tex": ["% flow: K3.5", "Text."]])
        #expect(result.exitCode == 1)
        #expect(result.stdout.first?.hasPrefix("not read | main.tex:3 | ") == true, "\(result.stdout)")
    }

    @Test func `A conditional is passed over up to its else, a file named inside one whole, and one without an end not at all`() throws {
        let result = try Self.run([
            "main.tex": [
                "% flow: K3.4", "Text.",
                "\\iffalse", "\\input{two}", "\\else", "% flow: K3.5", "Text.", "\\fi",
                "\\newcommand{\\hide}{\\iffalse}", "% flow: K4.2", "Text.",
                "\\iffalse", "% flow: K4.1", "Text.",
            ],
            "two.tex": ["% flow: K5.1", "Text."],
        ])
        #expect(result == CommandResult(stdout: [
            "flow markers: version 3, 4 marker(s) for 4 of 6 positions; 0 marker problem(s), 0 position(s) out of order, "
                + "0 run(s) of text outside the flow",
        ], exitCode: 0))
    }

    @Test func `A file ends at endinput, and one that is named twice is read once`() throws {
        let result = try Self.run([
            "main.tex": ["\\input{two}", "\\input{two}"],
            "two.tex": ["% flow: K3.4", "Text.", "\\endinput", "% flow: K3.5", "Text."],
        ])
        #expect(result == CommandResult(stdout: [
            "outside | main.tex:1-2 | \\input{two}",
            "flow markers: version 3, 1 marker(s) for 1 of 6 positions; 0 marker problem(s), 0 position(s) out of order, "
                + "1 run(s) of text outside the flow",
        ], exitCode: 0))
    }

    @Test func `A marker after a byte-order mark is a marker`() throws {
        let result = try Self.run(["main.tex": ["\u{FEFF}% flow: K3.4", "Text."]])
        #expect(result.stdout.last?.hasPrefix("flow markers: version 3, 1 marker(s) for 1 of 6 positions; ") == true)
        #expect(result.exitCode == 0)
    }

    @Test func `An environment that has no end is said, and an id named twice by one marker`() throws {
        let unclosed = try Self.run(["main.tex": ["% flow: K3.4", "Text.", "\\begin{verbatim}", "% flow: K3.5", "Text."]])
        #expect(unclosed.stdout.first == "not read | main.tex:3 | verbatim begins here and has no end, so no marker is looked for after it")
        #expect(unclosed.exitCode == 1)
        let twice = try Self.run(["main.tex": ["% flow: K3.4, K3.4", "Text."]])
        #expect(twice.stdout.first == "marker | main.tex:1 | names K3.4 twice")
    }

    // spec-example: flow-markers / arguments the command refuses
    @Test(arguments: [
        (["markers", ".", "--tex", "paper.md"], "paper.md is not a LaTeX file: only the LaTeX form of a marker is defined"),
        (["markers", ".", "--tex", "none.tex"], "none.tex not found, or not a UTF-8 file"),
        (["markers", ".", "--tex", "main.tex", "--ideas", "K3-K9"], "FLOW.md holds no idea K9"),
        (["markers", ".", "--tex", "main.tex", "--ideas", "K5-K3"], "K3 comes before K5 in FLOW.md"),
        (["markers", ".", "--tex", "main.tex", "--ideas", "K3.4"], "--ideas takes one idea id, or the first and the last with a hyphen between them, such as K1-K9"),
        (["markers", "", "--tex", "main.tex"], "the directory argument is empty"),
    ])
    func `A wrong argument ends the command with 2`(arguments: [String], message: String) throws {
        let box = try FlowBox()
        try box.lay(FlowCase.text(Self.flow), version: 3)
        try box.write(FlowCase.text(Self.agreeing), to: "main.tex")
        #expect(box.run(arguments) == CommandResult(stderr: ["flow markers: \(message)"], exitCode: 2))
        #expect(box.run(["markers", "."]).exitCode == 2)
        #expect(box.run(["markers", "--help"]).stdout.joined(separator: "\n").contains("% flow: end"))
    }

    @Test func `A flow outside the format is refused`() throws {
        let result = try Self.run(["main.tex": Self.agreeing], flow: Self.flow + ["### K9"])
        #expect(result == CommandResult(stderr: ["flow markers: FLOW.md:15: not a line of the format"], exitCode: 2))
    }

    @Test func `A long manuscript is compared in reasonable time`() {
        // Two thousand markers in the reverse of their order: every pair is a choice.
        let start = Date()
        let result = FlowMarkers.outOfOrder((0..<2000).reversed().map { [$0] })
        #expect(result.aside.count == 1999 && result.ambiguous)
        #expect(Date().timeIntervalSince(start) < 30)
    }
}
