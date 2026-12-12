import Foundation
import RadarCore

enum LibraryTests {
    static func run() throws {
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: temp) }
        let current = temp.appendingPathComponent("AI Product Radar", isDirectory: true)
        let previous = temp.appendingPathComponent("Relaywatch", isDirectory: true)
        try FileManager.default.createDirectory(at: previous, withIntermediateDirectories: true)
        precondition(RadarLibrary.directory(in: temp) == current)
        for name in ["social.json", "library.json"] {
            let file = previous.appendingPathComponent(name)
            try Data("retained".utf8).write(to: file)
            precondition(RadarLibrary.directory(in: temp) == previous)
            try FileManager.default.removeItem(at: file)
        }
        try FileManager.default.createDirectory(at: current, withIntermediateDirectories: true)
        try Data("{}".utf8).write(to: current.appendingPathComponent("social.json"))
        try Data("{}".utf8).write(to: previous.appendingPathComponent("library.json"))
        precondition(RadarLibrary.directory(in: temp) == current)
        print("Fresh install and in-place upgrade checks passed.")
    }
}
