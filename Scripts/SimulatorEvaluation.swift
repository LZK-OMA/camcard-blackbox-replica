// 仅由 run_simulator_evaluation.sh 编译。用 iOS 模拟器的 UIKit 和 Vision 调用正式扫描流程。
import Foundation
import UIKit

private struct Input: Decodable {
    let id: String
    let raw_text: String
}

private struct Row: Encodable {
    let id: String
    let fields: ParsedCardFields
    let ocrRawText: String
    let textBeforeLocalReview: String?
    let usedColumnLayout: Bool
    let rotationDegrees: Int
    let emailAlternatives: [String]
    let didDetectCardBoundary: Bool
    let meanConfidence: Float
    let durationMilliseconds: Double
}

private struct Baseline: Encodable {
    let id: String
    let fields: ParsedCardFields
}

@main
struct SimulatorEvaluation {
    static func main() async throws {
        let root = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
        let output = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
        let input = try Data(contentsOf: root.appendingPathComponent("ground_truth.json"))
        let samples = try JSONDecoder().decode([Input].self, from: input)
        guard samples.count == 30, Set(samples.map(\.id)).count == 30 else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let pipeline = CardScanPipeline()
        var rows: [Row] = []
        for sample in samples {
            let file = root.appendingPathComponent("Fixtures/Images/\(sample.id).png")
            guard let image = UIImage(contentsOfFile: file.path) else { throw CardScanError.invalidImage }
            let start = Date()
            let outcome = await pipeline.correct(image)
            let ocr = try await pipeline.recognize(outcome.processedImage)
            let fields = pipeline.extract(ocr.rawText)
            rows.append(Row(id: sample.id, fields: fields, ocrRawText: ocr.rawText,
                            textBeforeLocalReview: ocr.textBeforeLocalReview,
                            usedColumnLayout: ocr.usedColumnLayout, rotationDegrees: ocr.rotationDegrees,
                            emailAlternatives: ocr.emailAlternatives,
                            didDetectCardBoundary: outcome.didDetectCardBoundary,
                            meanConfidence: ocr.meanConfidence,
                            durationMilliseconds: Date().timeIntervalSince(start) * 1000))
        }
        let baseline = samples.map { Baseline(id: $0.id, fields: pipeline.extract($0.raw_text)) }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        try encoder.encode(["results": rows]).write(to: output.appendingPathComponent("ocr_results.json"), options: .atomic)
        try encoder.encode(["results": baseline]).write(to: output.appendingPathComponent("parser_results.json"), options: .atomic)
        print("iOS Simulator \(ProcessInfo.processInfo.operatingSystemVersionString) · \(rows.count) 张")
    }
}
