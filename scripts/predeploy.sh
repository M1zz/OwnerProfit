#!/bin/sh
# 배포 전 게이트 — 여기서 실패하면 DeployBar 가 아카이브를 만들지 않는다.
# 테스트 타겟이 아직 없어서 Release 빌드가 되는지만 본다.
set -e
ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
cd "$ROOT"

echo "▶︎ Release 빌드 (OwnerProfit)"
xcodebuild -project OwnerProfit.xcodeproj -scheme OwnerProfit -configuration Release \
  -destination 'generic/platform=iOS Simulator' -quiet build

echo "✅ 게이트 통과 — 배포 가능"
