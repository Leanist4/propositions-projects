import Foundation
import Testing
@testable import PropositionsKit

/// Runs of a Python tool of the plugin beside the Swift command that is its port.
enum PythonToolRuns {
    struct Run: Equatable {
        let stdout: String
        let stderr: String
        let exit: Int32

        init(stdout: String, stderr: String, exit: Int32) { (self.stdout, self.stderr, self.exit) = (stdout, stderr, exit) }

        init(_ result: CommandResult) {
            self.init(stdout: result.stdout.map { $0 + "\n" }.joined(), stderr: result.stderr.map { $0 + "\n" }.joined(), exit: result.exitCode)
        }
    }

    /// What the script prints for each directory and arguments, all in one process of Python.
    static func python(_ script: String, _ runs: [(directory: URL, arguments: [String])]) throws -> [Run] {
        let program = """
            import contextlib, io, json, os, runpy, sys, warnings
            warnings.simplefilter("ignore")
            script, out = sys.argv[1], []
            for directory, arguments in json.load(sys.stdin):
                os.chdir(directory)
                sys.argv = [script] + arguments
                o, e, code = io.StringIO(newline=""), io.StringIO(newline=""), 0
                with contextlib.redirect_stdout(o), contextlib.redirect_stderr(e):
                    try:
                        runpy.run_path(script, run_name="__main__")
                    except SystemExit as stop:
                        code = stop.code or 0
                out.append([o.getvalue(), e.getvalue(), code])
            sys.__stdout__.write(json.dumps(out))
            """
        let process = Process()
        process.executableURL = URL(fileURLWithPath: try #require(ParityTests.interpreter))
        process.arguments = ["-c", program, repositoryRoot.appendingPathComponent("plugins/propositions/scripts/\(script)").path]
        let input = Pipe(), output = Pipe()
        process.standardInput = input
        process.standardOutput = output
        try process.run()
        let data = try JSONSerialization.data(withJSONObject: runs.map { [$0.directory.path, $0.arguments] as [Any] })
        let writer = Thread { input.fileHandleForWriting.write(data); input.fileHandleForWriting.closeFile() }
        writer.start()
        let printed = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        let rows = try #require(try JSONSerialization.jsonObject(with: printed) as? [[Any]])
        return try rows.map { row in
            Run(stdout: try #require(row[0] as? String), stderr: try #require(row[1] as? String), exit: Int32(try #require(row[2] as? Int)))
        }
    }

    /// Random numbers that are the same on every run (SplitMix64), so that a case that fails can be found again.
    struct Dice: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }
        mutating func one<T>(of items: [T]) -> T { items[Int(next() % UInt64(items.count))] }
        mutating func number(_ range: ClosedRange<Int>) -> Int { range.lowerBound + Int(next() % UInt64(range.count)) }
        /// True once in `times`.
        mutating func hits(_ times: Int) -> Bool { next() % UInt64(times) == 0 }
    }

    /// A report file, whose lists name each unit of each rule once.
    static func report(_ url: URL) throws -> JSONValue {
        let report = try JSONValue.parse(String(contentsOf: url, encoding: .utf8))
        for rule in try #require(report["rules"]?.array) {
            let units = units(rule, "examined") + units(rule, "nothing_to_compare") + units(rule, "skipped")
            #expect(Set(units.map { JSONKey($0) }).count == units.count, "\(rule["id"]?.string ?? ""): \(units)")
            let examined = Set(keys(rule, "examined"))
            for finding in rule["findings"]?.array ?? [] { #expect(examined.contains(JSONKey(finding["unit"]!.string!))) }
        }
        return report
    }

    private static func keys(_ rule: JSONValue, _ list: String) -> [JSONKey] { units(rule, list).map { JSONKey($0) } }

    static func units(_ rule: JSONValue, _ list: String) -> [String] {
        (rule[list]?.array ?? []).map { $0.string ?? $0["unit"]!.string! }
    }

    static func rule(_ report: JSONValue, _ id: String) throws -> JSONValue {
        try #require(report["rules"]?.array?.first { $0["id"]?.string == id })
    }
}
