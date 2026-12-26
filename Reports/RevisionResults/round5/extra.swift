import UIKit
import Foundation
private struct Row: Encodable {
    let id: String
    let fields: ParsedCardFields
    let ocrRawText: String
    let textBeforeLocalReview: String?
    let rotationDegrees: Int
    let emailAlternatives: [String]
    let meanConfidence: Float
}
@main struct Extra {
    static func main() async throws {
        let root = CommandLine.arguments[1] + "/Fixtures/"
        let output = CommandLine.arguments[2] + "/extra.json"
        let pipeline = CardScanPipeline()
        var rows = [Row]()
        let names = try FileManager.default.contentsOfDirectory(atPath: root + "Regression").filter { $0.hasSuffix(".png") }.sorted()
        guard names.count == 10 else { throw CardScanError.invalidImage }
        for name in names + ["TC14-rot270.png","TC04-rot270.png","TC20-rot270.png","TC01-rot270.png"] {
            let image: UIImage?
            if names.contains(name) {
                image = UIImage(contentsOfFile: root + "Regression/" + name)
            } else if name == "TC14-rot270.png" {
                image = UIImage(contentsOfFile: root + "Orientation/" + name)
            } else {
                guard let source = UIImage(contentsOfFile: root + "Images/" + name.prefix(4) + ".png") else { throw CardScanError.invalidImage }
                image = CardPerspectiveCorrector.rotated(source, by: .right)
            }
            guard let input = image else { throw CardScanError.invalidImage }
            let crop = await pipeline.correct(input)
            let ocr = try await pipeline.recognize(crop.processedImage)
            let fields = pipeline.extract(ocr.rawText)
            rows.append(Row(id: String(name.dropLast(4)), fields: fields, ocrRawText: ocr.rawText,
                            textBeforeLocalReview: ocr.textBeforeLocalReview, rotationDegrees: ocr.rotationDegrees,
                            emailAlternatives: ocr.emailAlternatives, meanConfidence: ocr.meanConfidence))
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        try encoder.encode(rows).write(to: URL(fileURLWithPath: output))
    }
}
