#!/bin/bash
# 打出两个安装包到 dist/,用来上传到 GitHub Releases(需要在 Mac 上运行)
#   FlipClock-Windows.zip  网页版 + 启动器,解压后双击 Start-FlipClock.bat
#   FlipClock-Mac.zip      Mac 原生版 App(Apple 芯片 + Intel 通用)
set -euo pipefail
cd "$(dirname "$0")"

rm -rf dist
mkdir -p dist/FlipClock-Windows

cp -R index.html manifest.webmanifest sw.js icons windows/Start-FlipClock.bat dist/FlipClock-Windows/
(cd dist && zip -qr -X FlipClock-Windows.zip FlipClock-Windows)

mac/build.sh --no-install
ditto -c -k --keepParent "mac/build/翻页时钟.app" dist/FlipClock-Mac.zip

rm -rf dist/FlipClock-Windows
ls -lh dist
