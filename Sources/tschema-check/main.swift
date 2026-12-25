import Foundation
import PropositionsKit

// What the command does is in PropositionsKit, so that it can be tested without a process.
let directory = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let result = TschemaCheckCLI.run(Array(CommandLine.arguments.dropFirst()), workingDirectory: directory)
result.stdout.forEach { print($0) }
result.stderr.forEach { FileHandle.standardError.write(Data(($0 + "\n").utf8)) }
exit(result.exitCode)
