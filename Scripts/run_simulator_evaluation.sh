#!/usr/bin/env bash
# 在已启动的专用模拟器上执行 iOS 扫描核心，与 macOS 评测分开保存。
set -euo pipefail
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
udid="${SIMULATOR_UDID:?请指定已启动的专用 iOS 模拟器 UDID}"
mkdir -p .build/ios-evaluation Reports/RevisionResults
out="$(mktemp -d "$PWD/Reports/RevisionResults/ios-$(date +%Y%m%d-%H%M%S)-XXXXXX")"
echo "iOS 模拟器评测目录 $out"
exe="$PWD/.build/ios-evaluation/scan"
xcrun --sdk iphonesimulator swiftc -target "$(uname -m)-apple-ios17.4-simulator" \
  -sdk "$(xcrun --sdk iphonesimulator --show-sdk-path)" \
  Source/Models/{BusinessCard,CardFormValues,ScanDraft}.swift \
  Source/Services/{CardScanPipeline,SampleCardFactory}.swift Source/Common/ManualCardQuad.swift \
  Source/CamCardCore/BusinessCardFieldParser.swift Scripts/SimulatorEvaluation.swift -o "$exe"
xcrun simctl spawn "$udid" "$exe" "$PWD" "$out"
python3 Scripts/evaluate.py --ios-simulator --strict --strict-e2e \
  --ocr-results "$out/ocr_results.json" --baseline-results "$out/parser_results.json" \
  --out-report "$out/AccuracyReport.md" --out-metrics "$out/metrics.json"
