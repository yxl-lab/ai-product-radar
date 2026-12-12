import Foundation

public enum RadarLibrary {
    public static func directory(in base: URL) -> URL {
        let folder = base.appendingPathComponent("AI Product Radar", isDirectory: true)
        let legacy = base.appendingPathComponent("Relaywatch", isDirectory: true)
        let hasFiles: (URL) -> Bool = { path in
            ["library.json", "social.json"].contains {
                FileManager.default.fileExists(atPath: path.appendingPathComponent($0).path)
            }
        }
        return !hasFiles(folder) && hasFiles(legacy) ? legacy : folder
    }
}
