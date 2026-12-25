import Foundation
import UIKit

enum PhotoStorage {
    private static var photosDirectory: URL {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let dir = documents.appendingPathComponent("photos", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    /// Saves a UIImage as JPEG inside `Documents/photos/<UUID>.jpg` and returns the relative filename.
    static func save(_ image: UIImage) throws -> String {
        let filename = "\(UUID().uuidString).jpg"
        let destination = photosDirectory.appendingPathComponent(filename)
        guard let data = image.jpegData(compressionQuality: 0.85) else {
            throw CocoaError(.fileWriteUnknown)
        }
        try data.write(to: destination, options: .atomic)
        return filename
    }

    /// Resolves either a stored relative filename or an absolute path to a valid local file URL.
    static func resolvedURL(for storedPath: String) -> URL? {
        let trimmed = storedPath.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let directURL = URL(fileURLWithPath: trimmed)
        if FileManager.default.fileExists(atPath: directURL.path) {
            return directURL
        }

        let filename = (trimmed as NSString).lastPathComponent
        let candidate = photosDirectory.appendingPathComponent(filename)
        if FileManager.default.fileExists(atPath: candidate.path) {
            return candidate
        }

        return nil
    }

    static func loadImage(for storedPath: String) -> UIImage? {
        guard let url = resolvedURL(for: storedPath) else { return nil }
        return UIImage(contentsOfFile: url.path)
    }

    static func deletePhoto(for storedPath: String) {
        guard let url = resolvedURL(for: storedPath) else { return }
        try? FileManager.default.removeItem(at: url)
    }
}
