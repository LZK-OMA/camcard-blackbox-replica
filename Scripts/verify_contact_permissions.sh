#!/usr/bin/env bash
# 直接编译 App 的授权判断，避免 macOS SwiftPM 跳过 iOS 18 的 .limited 分支。
# 不申请系统权限，不读写通讯录。
set -euo pipefail
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
udid="${SIMULATOR_UDID:?请指定已启动的 iOS 18 或更新模拟器 UDID}"
out="$PWD/.build/contact-check"
mkdir -p "$out"
cat > "$out/main.swift" <<'SWIFT'
import Contacts
import Foundation

@MainActor
func verify() {
    precondition(ContactExporter.canCreateContact(.authorized))
    precondition(ContactExporter.canCreateContact(.limited))
    precondition(!ContactExporter.canCreateContact(.denied))
    precondition(!ContactExporter.canCreateContact(.restricted))
    precondition(!ContactExporter.canCreateContact(.notDetermined))
    print("iOS 联系人授权策略检查通过，含 limited")
}
MainActor.assumeIsolated { verify() }
SWIFT
xcrun --sdk iphonesimulator swiftc -target "$(uname -m)-apple-ios18.0-simulator" \
    -sdk "$(xcrun --sdk iphonesimulator --show-sdk-path)" \
    Source/Models/{BusinessCard,CardFormValues,ScanDraft}.swift \
    Source/Services/ContactExporter.swift "$out/main.swift" -o "$out/check"
xcrun simctl spawn "$udid" "$out/check"
