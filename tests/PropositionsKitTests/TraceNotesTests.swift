import Foundation
import Testing
@testable import PropositionsKit

/// The trace note after a requirement (`<!-- @trace … -->`) lists the files that implement it.
/// `spectra archive` fills it from what `git status` lists at that moment, so an editor workspace
/// file that git does not track became the only name in it (#67).
struct TraceNotesTests {
    /// The trace notes of every main specification, each with the specification it stands in.
    static func notes() throws -> [(spec: String, note: String)] {
        let specs = repositoryRoot.appendingPathComponent("openspec/specs")
        return try FileManager.default.contentsOfDirectory(atPath: specs.path).sorted().flatMap { name -> [(String, String)] in
            let file = specs.appendingPathComponent("\(name)/spec.md")
            guard FileManager.default.fileExists(atPath: file.path) else { return [] }
            return try String(contentsOf: file, encoding: .utf8).components(separatedBy: "<!-- @trace\n").dropFirst()
                .map { (name, $0.components(separatedBy: "-->")[0]) }
        }
    }

    @Test func `Every trace note names a file, and none names an editor workspace file`() throws {
        let notes = try Self.notes()
        try #require(notes.count > 100, "the trace notes were not found")
        for (spec, note) in notes {
            let files = note.split(separator: "\n").filter { $0.hasPrefix("  - ") }.map { $0.dropFirst(4) }
            #expect(!files.isEmpty, "\(spec) has a trace note without a file: \(note)")
            #expect(files.allSatisfy { !$0.isEmpty && !$0.hasSuffix(".code-workspace") }, "\(spec) names a workspace file: \(note)")
        }
    }

    @Test func `Git does not list an editor workspace file`() throws {
        let rules = try String(contentsOf: repositoryRoot.appendingPathComponent(".gitignore"), encoding: .utf8).split(separator: "\n")
        #expect(rules.contains("*.code-workspace"))
    }
}
