#!/usr/bin/env bash
# macOS + Xcode + iPhone 模拟器。无需真机，不重新生成图片。
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ "$(uname -s)" != Darwin ]]; then
    echo "请在安装了 Xcode 的 Mac 上运行。" >&2
    exit 2
fi
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
out="$PWD/Reports/RevisionResults"
mkdir -p "$out"
run="$(mktemp -d "$out/run-$(date +%Y%m%d-%H%M%S)-XXXXXX")"
echo "本轮日志保存到 $run"
xcodebuild -version | tee "$run/environment.txt"
swift --version | tee -a "$run/environment.txt"
xcrun simctl list devices available -j > "$run/devices.json"

# 明确指定 UDID 时优先使用，否则选已启动的 iPhone 或最新可用 iOS 中的 iPhone。
udid="${SIMULATOR_UDID:-}"
if [[ -z "$udid" ]]; then
    udid="$(python3 - "$run/devices.json" <<'PY'
import json, sys
candidates = []
for runtime, devices in json.load(open(sys.argv[1]))["devices"].items():
    if ".iOS-" not in runtime:
        continue
    version = tuple(int(n) for n in runtime.split(".iOS-")[-1].split("-") if n.isdigit())
    if version < (17, 4):
        continue
    for device in devices:
        if device["name"].startswith("iPhone"):
            candidates.append((device["state"] == "Booted", version, device["name"], device["udid"]))
if candidates:
    print(max(candidates)[-1])
PY
)"
fi

status=0
# 分开运行，避免某一类失败阻断其他验收。
swift test --disable-sandbox --skip EvaluationEvidenceTests 2>&1 | tee "$run/logic.log" || status=1
if bash Scripts/run_evaluation.sh --strict 2>&1 | tee "$run/vision.log"; then
    cp "$out/"*.json "$out/AccuracyReport.md" "$run/"
else
    echo "本轮采证或抽取门槛未通过，请核对 vision.log 和输出时间。"
    status=1
fi
if [[ -z "$udid" ]]; then
    echo "未找到 iOS 17.4 或更新的 iPhone 模拟器，UI 测试未执行。" >&2
    status=1
else
    echo "Simulator $udid" | tee -a "$run/environment.txt"
    xcodebuild test -project CamCardApp.xcodeproj -scheme CamCardAppUITests \
        -configuration Debug -destination "platform=iOS Simulator,id=$udid" \
        -parallel-testing-enabled NO -derivedDataPath "$PWD/.build/ios" \
        -resultBundlePath "$run/Simulator.xcresult" \
        2>&1 | tee "$run/simulator.log" || status=1
fi
echo "状态码 $status。请另行核对人工用例、传真差异和端到端指标。真机相关项目未验证。"
exit "$status"
