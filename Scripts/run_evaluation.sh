#!/usr/bin/env bash
# 保持评测输入固定，避免重画样本或覆盖第一次作业结果。
set -euo pipefail
cd "$(dirname "$0")/.."

echo "==> 1/2 图片 → Vision OCR → 字段抽取"
DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}" \
  swift test --disable-sandbox --filter EvaluationEvidenceTests

echo "==> 2/2 计算指标并生成报告"
python3 Scripts/evaluate.py "$@"
