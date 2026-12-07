#!/bin/sh
# 앱스토어 원본 스크린샷을 찍는다. 사용: take_screenshots.sh <시뮬레이터 UDID> <iphone|ipad>
# 예시 데이터를 넣고 `-ScreenshotScene` 실행 인자로 화면을 골라 docs/screenshots/raw/<기기>/ 에 저장한다.
set -e
cd "$(git rev-parse --show-toplevel)"
UDID="$1"; KIND="$2"
BUNDLE=com.leeo.ownerprofit
OUT="docs/screenshots/raw/$KIND"
DD="build/screenshots"
mkdir -p "$OUT"

xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" >/dev/null
xcodebuild -project OwnerProfit.xcodeproj -scheme OwnerProfit -configuration Debug \
  -destination "id=$UDID" -derivedDataPath "$DD" -quiet build
xcrun simctl install "$UDID" "$DD/Build/Products/Debug-iphonesimulator/OwnerProfit.app"
xcrun simctl status_bar "$UDID" override --time "9:41" --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
xcrun simctl ui "$UDID" appearance light

DATA="$(xcrun simctl get_app_container "$UDID" $BUNDLE data)"
python3 scripts/screenshot_seed.py "$DATA/Documents/business.json"

FAILED=""
shot() { # <파일 이름> <장면>
  xcrun simctl terminate "$UDID" $BUNDLE 2>/dev/null || true
  xcrun simctl launch "$UDID" $BUNDLE -ScreenshotScene "$2" >/dev/null
  sleep 3
  xcrun simctl io "$UDID" screenshot "$OUT/$1.png" >/dev/null 2>&1 || FAILED="$FAILED $1"
}
shot 01-result 결과
[ "$KIND" = iphone ] && shot 02-list 목록
shot 03-cost 비용
shot 04-owner "사장님 본인"
shot 05-fee 수수료

xcrun simctl status_bar "$UDID" clear
if [ -n "$FAILED" ]; then echo "❌ 못 찍은 그림:$FAILED"; exit 1; fi
echo "✅ $OUT"
