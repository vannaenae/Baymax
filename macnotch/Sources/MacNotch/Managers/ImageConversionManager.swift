import Foundation
import ImageIO
import UniformTypeIdentifiers

enum ImageConversionError: Error {
    case unreadable
    case unwritable
}

/// Converts an image file to a different format via the public ImageIO
/// framework — no third-party imaging library needed.
enum ImageConversionManager {
    static func convert(_ source: URL, to destination: URL, type: UTType) throws {
        guard let imageSource = CGImageSourceCreateWithURL(source as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(imageSource, 0, nil)
        else { throw ImageConversionError.unreadable }

        guard let destinationRef = CGImageDestinationCreateWithURL(destination as CFURL, type.identifier as CFString, 1, nil) else {
            throw ImageConversionError.unwritable
        }
        CGImageDestinationAddImage(destinationRef, image, nil)
        guard CGImageDestinationFinalize(destinationRef) else {
            throw ImageConversionError.unwritable
        }
    }
}
