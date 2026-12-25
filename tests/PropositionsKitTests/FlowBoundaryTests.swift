import Foundation
import Testing
@testable import PropositionsKit

/// What stands in the rest of the repository while no skill calls the flow renumber commands: the
/// id rules of the capability `flow-file`, the skills of the capability `flow-skills`, and a
/// `plugins/` tree that names neither the commands nor a mapping file.
struct FlowBoundaryTests {
    static func text(_ rel: String) throws -> String {
        try String(contentsOf: repositoryRoot.appendingPathComponent(rel), encoding: .utf8)
    }

    /// Every regular file under `plugins/`, with its path from the repository root.
    static func pluginFiles() throws -> [(rel: String, url: URL)] {
        let root = repositoryRoot.appendingPathComponent("plugins")
        let walker = try #require(FileManager.default.enumerator(at: root, includingPropertiesForKeys: [.isRegularFileKey]))
        var files: [(String, URL)] = []
        for case let url as URL in walker where (try url.resourceValues(forKeys: [.isRegularFileKey])).isRegularFile == true {
            files.append((String(url.path.dropFirst(repositoryRoot.path.count + 1)), url))
        }
        return files
    }

    // spec-example: flow-renumber / what stands while no skill calls the commands
    @Test func `The id rules, the skills and the plugins stand as they are while no skill calls the commands`() throws {
        let flowFile = try Self.text("openspec/specs/flow-file/spec.md")
        #expect(flowFile.contains("The prefix of a position id SHALL NOT change afterwards"))
        #expect(flowFile.contains("An id that has left the flow SHALL NOT be given to another position."))

        let flowSkills = try Self.text("openspec/specs/flow-skills/spec.md")
        #expect(flowSkills.contains("SHALL ship exactly these six skills, each in"))

        let directory = repositoryRoot.appendingPathComponent("plugins/flow/skills")
        // `.DS_Store` is the Finder's; any other name that begins with a period counts.
        let skills = try FileManager.default.contentsOfDirectory(atPath: directory.path).filter { $0 != ".DS_Store" }.sorted()
        #expect(skills == ["flow-approve", "flow-draft", "flow-revise", "flow-status", "flow-sync", "flow-write"])
        for skill in skills {
            let kind = try FileManager.default.attributesOfItem(atPath: directory.appendingPathComponent(skill).path)[.type] as? FileAttributeType
            #expect(kind == .typeDirectory, "plugins/flow/skills/\(skill) is not a directory")
        }

        let files = try Self.pluginFiles()
        #expect(files.count > 20)
        for file in files {
            // The bytes of every file: one that is not text can name a command all the same.
            let bytes = try Data(contentsOf: file.url)
            for words in ["flow renumber", "renumber-check", "propositions flow id", "RENUMBER_v"] {
                #expect(bytes.range(of: Data(words.utf8)) == nil, "\(file.rel) names \(words)")
            }
        }
    }
}
