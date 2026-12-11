# 翻页时钟

一个 Fliqlo 风格的数字翻页时钟，**固定显示北京时间**。可以全屏当桌面钟，也可以缩成一个始终置顶的小窗；全屏时系统通知照常弹出，不会错过消息。Windows 和 Mac 都能用。

![翻页时钟](docs/screenshot.png)

## 安装

| 你的电脑 | 方法 |
| --- | --- |
| **Windows**（推荐） | 用 Edge 打开 **[yyhg707.github.io/flip-clock](https://yyhg707.github.io/flip-clock/)**，点右下角「安装到电脑」。装好后桌面和开始菜单里会有「翻页时钟」图标，断网也能用 |
| **Windows**（安装包） | 下载 **[FlipClock-Windows.zip](https://github.com/yyhg707/flip-clock/releases/latest/download/FlipClock-Windows.zip)**，解压后双击 `Start-FlipClock.bat` |
| **Mac** | 下载 **[FlipClock-Mac.zip](https://github.com/yyhg707/flip-clock/releases/latest/download/FlipClock-Mac.zip)**，解压后把「翻页时钟」拖进「应用程序」。也可以像 Windows 一样，用 Chrome 打开网址安装 |
| 其他 | 任何浏览器打开网址都能直接用 |

**第一次打开被系统拦截？** 这个应用没有向微软或苹果付费签名，所以系统会提示一次，确认后以后就不会再问：

- Windows：在提示框里点「运行」，或点「更多信息 → 仍要运行」
- Mac：打开「系统设置 → 隐私与安全性」，在页面下方找到「翻页时钟」，点「仍要打开」

## 使用

| 操作 | 方法 |
| --- | --- |
| 全屏 / 退出全屏 | 按 `F`，或双击时钟；`Esc` 也能退出 |
| 置顶小窗 | 按 `P`，浮在所有窗口最上层，可以拖动、调大小；双击小窗收回 |
| 显示 / 隐藏秒 | 按 `S` |

鼠标停 2.5 秒后，按钮和光标会自动隐藏。用 Edge 或 Chrome 时，全屏期间屏幕不会自动熄灭。

Mac 安装包是原生 App，打开后在菜单栏右侧显示一个「钟」字，全屏、置顶、退出都在这个菜单里。

## 常见问题

**Windows 全屏时收不到通知？** 这是 Windows 的默认设置：全屏时会自动开启勿扰。关闭方法：设置 → 系统 → 通知 → 自动开启勿扰模式 → 取消勾选「使用全屏模式下的应用时」。

**按 `P` 没反应？** 置顶小窗只有 Edge 和 Chrome 支持，Safari、Firefox 不行。

**人在国外会显示错吗？** 不会。时钟固定按北京时间显示，跟电脑的时区设置无关。

## 为什么这样做

- **想开就开、想关就关**：做成独立的小工具，而不是只在电脑闲置时才出现的屏保
- **不挡消息**：窗口层级没有抬高，也没有隐藏系统界面，所以通知始终显示在时钟上面
- **轻**：网页版没有任何第三方依赖，整个应用几十 KB；如果用常见的 Electron 打包，一个时钟就要 100 MB 以上
- **两个版本长得一样**：网页版的绘制和翻页动画是从 Mac 原生版逐行移植过来的

## 开发

```
index.html            网页版：画面、动画、交互都在这一个文件里
manifest.webmanifest  让网页可以安装成应用
sw.js                 离线缓存
icons/  docs/         图标和截图
mac/                  Mac 原生版源码（Swift），运行 mac/build.sh 编译并安装
windows/              Windows 安装包里的启动器
release.sh            打出两个安装包到 dist/
```

网页版不需要构建，改完刷新浏览器就能看到效果。推送到 `main` 分支后，网址上的内容会在一两分钟内自动更新。

## 许可证

[MIT](LICENSE)：可以自由使用、修改和分发，保留版权声明即可。
