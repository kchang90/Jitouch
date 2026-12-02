# 更新日志

[English](CHANGELOG.en.md) · [简体中文](CHANGELOG.md)

## 2.85.0 · 2026-12-02

2.85.0 新增了手势记录和测试窗口。误触后可以找到当时的绑定，刚设好的手势也可以直接试。

### 解决的问题

- **MacBook 多指误触。** 菜单栏的「最近手势」保留本机最近三分钟的记录。遇到三指或四指误触，点「这是误触」即可为这条绑定屏蔽相似的触碰。新配置默认关闭额外防误触，升级时沿用已保存的设置。
- **绑定后难以确认是否生效。** 「试一下」列出已设置的触控板、妙控鼠标和绘制手势。实际命中的绑定旁会打勾，右侧显示动作效果。
- **按住说话时，快捷键过早释放。** 四指按压现在可以一直按住语音键，松手时再释放。也支持单独绑定 Fn、左 Option 或右 Option。外接键盘没有 Fn 时，可从「选择按键」中指定。
- **妙控触控板斜放时，右侧轻点容易漏认。** 在「试一下」里按平时的姿势轻点三次，再分别试一次左、右轻点即可保存校准结果。

「通用」中可以查看和复制版本号。「帮助与诊断」支持导出一次手势测试的结果。

### 场景截图

**在 Safari 里误关了标签页。** 第一行记录了触发关闭操作的四指按压。点这一行的「这是误触」即可添加规则。

![最近手势：Safari 的四指按压触发了关闭标签页](docs/images/recent-zh-Hans.png)

**测试三指轻触刷新。** 左侧的勾表示识别到了三指轻触，右侧示例网页显示这次刷新的时间。

![试一下：三指轻触绑定已打勾，示例网页显示刷新时间](docs/images/practice-zh-Hans.png)

### 下载

Apple 芯片 Mac，macOS 13 或更高版本。微信输入法和豆包对模拟 Fn 的响应仍待实机验证。

[DMG](https://github.com/kchang90/Jitouch/releases/download/v2.85.0/Jitouch-Modern-2.85.0-arm64.dmg) · [App ZIP](https://github.com/kchang90/Jitouch/releases/download/v2.85.0/Jitouch-Modern-2.85.0-arm64-app.zip)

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
