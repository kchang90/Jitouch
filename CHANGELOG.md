# 更新日志

## Jitouch Modern 2.84.0 · 2026-11-29

**相较于 2.83.2：**这次补上了中文界面和手势动画，并改进了快捷键触发、内置触控板防误触，以及妙控触控板的轻点识别。

### 更新了什么

- **看得懂手势怎么做了。** 之前设置里只有手势名称；现在点击手势旁的图标，就能看动作演示。触控板、妙控鼠标和绘制手势共提供 93 个演示。
- **界面会跟随 Mac 的语言。** 之前设置主要是英文；现在按系统语言显示简体中文、繁体中文或英文，同一个安装包即可在中文和英文 Mac 上使用。
- **手势绑定快捷键更可靠。** 之前把微信输入法语音快捷键“左 Option + 反斜杠”绑到手势后，可能只打出 `«`，没有唤起语音。现在新录制的快捷键会保留左、右修饰键及按键顺序，也可选择保持当前窗口焦点。**升级后请重新录制旧快捷键绑定。**
- **减少 MacBook 触控板误触。** 之前左手碰到触控板边缘，可能意外触发三指、四指轻触或按压；现在会识别并拦截这类接触。可在设置中关闭这项保护。
- **改善妙控触控板的双指轻点。** 之前中指停留、右侧无名指轻点时，右键手势可能漏识别；现在更容易识别短促、轻柔或连续的轻点。两指连线有斜度时，可在设置中调整轻点角度。

### 下载与安装

[下载 DMG 安装包](https://github.com/kchang90/Jitouch/releases/download/v2.84.0/Jitouch-Modern-2.84.0-arm64.dmg) · [下载 App 压缩包](https://github.com/kchang90/Jitouch/releases/download/v2.84.0/Jitouch-Modern-2.84.0-arm64-app.zip)

适用于 Apple 芯片 Mac，最低 macOS 13。退出旧版后，打开 DMG 或解压 App 压缩包，把 `Jitouch Modern.app` 拖到“应用程序”。

**验证情况：**构建与自动化测试已通过。微信输入法、豆包的实际语音唤醒效果，以及不同触控板角度下的识别效果，还需要在对应设备上继续验证。

**项目来源：**本版由 [kchang90](https://github.com/kchang90/Jitouch) 基于 [kitjub/Jitouch 2.83.2](https://github.com/kitjub/Jitouch/commit/8c1dcbe49d00b78634f96bcc6addbeb350dcc72f) 修改；其上游来自 [JitouchApp 社区分支](https://github.com/JitouchApp/Jitouch)。[原版 Jitouch](https://github.com/sukolsak/jitouch) 由 Supasorn Suwajanakorn 和 Sukolsak Sakshuwong 开发。沿用 [GPL-3.0 许可证](LICENSE)。
