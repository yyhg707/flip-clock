#!/bin/bash
# 构建「翻页时钟」-> build/,渲染翻页过程自检图,并安装到 /Applications
set -euo pipefail
cd "$(dirname "$0")"

NAME="翻页时钟"
BIN="FlipClock"
APP="build/$NAME.app"

rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" build/frames

swiftc -O -target "$(uname -m)-apple-macos13.0" \
  -o "$APP/Contents/MacOS/$BIN" FlipClockView.swift main.swift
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
