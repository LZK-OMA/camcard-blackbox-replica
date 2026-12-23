#!/usr/bin/env bash
# 只对指定的专用 iOS 18 测试模拟器执行。按照片加入顺序定位，测试期间勿再添加照片。
set -euo pipefail
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
udid="${SIMULATOR_UDID:?请指定已启动的专用模拟器 UDID}"
stage="$(mktemp -d)"
case "${1:-}" in
    "")
        directory=Fixtures/Images
        photos=(TC20 TC14 TC07 TC04)
        testName=testImportedPhotos
        ;;
    --name)
        # 仅在临时目录为系统相册生成侧放副本，保留 TC01 的标准输入。
        directory="$stage/sideways"
        mkdir -p "$directory"
        sips --rotate 90 Fixtures/Images/TC01.png --out "$directory/TC01-rot270.png"
        shasum -a 256 "$directory/TC01-rot270.png"
        photos=(TC01-rot270)
        testName=testImportedSidewaysChineseNameSurvivesRelaunch
        ;;
    --orientation)
        directory=Fixtures/Orientation
        photos=(TC14-rot270)
        testName=testImported270AutomaticallyCorrectsFields
        ;;
    --exceptions)
        directory=Fixtures/Images
        photos=(TC04 TC14)
        testName=testR9PhotoReadCancellationBackgroundAndDecodeRetry
        ;;
    --regression)
        directory=Fixtures/Regression
        photos=(TC20-rot180 TC20-rot90 TC14-rot180 TC14-rot90 synthetic-05-uppercase synthetic-01-basic)
        testName=testImportedRegressionPhotos
        ;;
    *) echo "用法：bash Scripts/verify_photos.sh [--regression|--exceptions|--orientation|--name]" >&2; exit 2 ;;
esac
for sample in "${photos[@]}"; do
    cp "$directory/$sample.png" "$stage/$sample.png"
    touch "$stage/$sample.png"
    xcrun simctl addmedia "$udid" "$stage/$sample.png"
    sleep 1
done
xcodebuild test -project CamCardApp.xcodeproj -scheme CamCardAppUITests \
    -configuration Debug -destination "platform=iOS Simulator,id=$udid" \
    -parallel-testing-enabled NO -derivedDataPath "$PWD/.build/ios" \
    'OTHER_SWIFT_FLAGS=$(inherited) -DCAMCARD_PHOTO_TESTS' \
    -only-testing:CamCardAppUITests/ReferenceSuiteUITests/"$testName"
