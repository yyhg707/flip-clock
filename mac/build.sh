#!/bin/bash
# 构建「翻页时钟」-> build/(Apple 芯片 + Intel 通用版),渲染翻页过程自检图,并安装到 /Applications
set -euo pipefail
cd "$(dirname "$0")"

NAME="翻页时钟"
BIN="FlipClock"
APP="build/$NAME.app"

rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" build/frames

for ARCH in arm64 x86_64; do
  swiftc -O -target "$ARCH-apple-macos13.0" \
    -o "build/$BIN-$ARCH" FlipClockView.swift main.swift
done
lipo -create -output "$APP/Contents/MacOS/$BIN" "build/$BIN-arm64" "build/$BIN-x86_64"
rm "build/$BIN-arm64" "build/$BIN-x86_64"
cp Info.plist "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"

# 自检:把翻页动画的几帧落成 PNG
"$APP/Contents/MacOS/$BIN" --render "$PWD/build/frames"

if [ "${1:-}" = "--no-install" ]; then
  echo "已构建: $APP (未安装)"
  exit 0
fi

rm -rf "/Applications/$NAME.app"
ditto "$APP" "/Applications/$NAME.app"
echo "已安装: /Applications/$NAME.app"
