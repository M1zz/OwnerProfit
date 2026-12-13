#!/bin/sh
# 앱스토어 원본 스크린샷을 찍는다. 사용: take_screenshots.sh <시뮬레이터 UDID> <iphone|ipad> [ko|en]
# 예시 데이터를 넣고 `-ScreenshotScene` 실행 인자로 화면을 골라 저장한다.
#   ko(기본) → docs/screenshots/raw/<기기>/      en → docs/screenshots/raw/en/<기기>/
# 장면 이름은 항목의 역할 키(한국어)라 언어와 상관없이 같다.
set -e
cd "$(git rev-parse --show-toplevel)"
UDID="$1"; KIND="$2"; LANG_CODE="${3:-ko}"
BUNDLE=com.leeo.ownerprofit
if [ "$LANG_CODE" = ko ]; then OUT="docs/screenshots/raw/$KIND"; else OUT="docs/screenshots/raw/$LANG_CODE/$KIND"; fi
case "$LANG_CODE" in ko) LOCALE=ko_KR ;; en) LOCALE=en_US ;; *) LOCALE="$LANG_CODE" ;; esac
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
python3 scripts/screenshot_seed.py "$DATA/Documents/business.json" "$LANG_CODE"

FAILED=""
shot() { # <파일 이름> <장면>
  xcrun simctl terminate "$UDID" $BUNDLE 2>/dev/null || true
  xcrun simctl launch "$UDID" $BUNDLE -AppleLanguages "($LANG_CODE)" -AppleLocale "$LOCALE" -ScreenshotScene "$2" >/dev/null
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
