import Foundation
import Testing
@testable import PropositionsKit

/// The trace note after a requirement (`<!-- @trace … -->`) lists the files that implement it.
/// `spectra archive` takes them from the record of the change's tasks, or else from `git status`,
/// where an editor workspace file that git does not track was often the only name (#67).
struct TraceNotesTests {
    static func text(_ path: String) throws -> String {
        try String(contentsOf: repositoryRoot.appendingPathComponent(path), encoding: .utf8)
    }

    /// The trace notes of every main specification, each with the specification it stands in.
    static func notes() throws -> [(spec: String, note: String)] {
        let specs = repositoryRoot.appendingPathComponent("openspec/specs")
        return try FileManager.default.contentsOfDirectory(atPath: specs.path).sorted().flatMap { name -> [(String, String)] in
            guard FileManager.default.fileExists(atPath: specs.appendingPathComponent("\(name)/spec.md").path) else { return [] }
            return try text("openspec/specs/\(name)/spec.md").components(separatedBy: "<!-- @trace\n").dropFirst()
                .map { (name, $0.components(separatedBy: "-->")[0]) }
        }
    }

    // spectra-scenario: umbrella-marketplace-layout / The specifications are checked
    @Test func `Every trace note names a file that is there, and none names an editor workspace file`() throws {
        let notes = try Self.notes()
        try #require(!notes.isEmpty, "the trace notes were not found")
        for (spec, note) in notes {
            let files = note.split(separator: "\n").filter { $0.hasPrefix("  - ") }.map { String($0.dropFirst(4)) }
            #expect(files.contains { FileManager.default.fileExists(atPath: repositoryRoot.appendingPathComponent($0).path) },
                    "\(spec) has a trace note that names no file of the repository: \(note)")
            #expect(!files.contains { $0.hasSuffix(".code-workspace") }, "\(spec) names a workspace file: \(note)")
        }
    }

    // spectra-scenario: umbrella-marketplace-layout / The specifications are checked
    @Test func `CLAUDE.md says how the files of a change get into its trace notes`() throws {
        let instructions = try Self.text("CLAUDE.md")
        #expect(instructions.contains("`spectra task done --change <change> <task> --file <檔>`"))
        #expect(instructions.contains("封存跑完之前不要刪 `.spectra/touched/<change>.json`"))
    }
}
