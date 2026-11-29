# Jitouch Modern

**语言 / Language:** [简体中文](README.zh-Hans.md) · [English](README.md)

适用于 Apple 芯片 Mac 的触控板与妙控鼠标手势工具。可用手势切换窗口、执行快捷键等；设置界面会按系统语言显示中文或英文。当前版本为 **2.84.0**。查看[完整中文说明](README.zh-Hans.md)，或从 [Release 下载 DMG 安装包](https://github.com/kchang90/Jitouch/releases/download/v2.84.0/Jitouch-Modern-2.84.0-arm64.dmg) / [App 压缩包](https://github.com/kchang90/Jitouch/releases/download/v2.84.0/Jitouch-Modern-2.84.0-arm64-app.zip)。

**Jitouch for Apple Silicon and current macOS.** Extra multi-touch gestures for
your MacBook trackpad, Magic Trackpad and Magic Mouse: switch tabs, close
windows, snap windows left/right, jump between windows, and more.

**Version 2.84.0** follows the macOS preferred language (Simplified Chinese, Traditional Chinese or English, with English as the fallback). It restores gesture previews and updates shortcut playback, accidental-touch rejection and external trackpad settings. [Release notes and examples](CHANGELOG.md)

This community edition is maintained by [kchang90](https://github.com/kchang90). It is based directly on [kitjub/Jitouch v2.83.2](https://github.com/kitjub/Jitouch/tree/v2.83.2), which modernized [Aaron Kollasch’s community fork](https://github.com/JitouchApp/Jitouch) of [the original Jitouch](https://github.com/sukolsak/jitouch) by Supasorn Suwajanakorn and Sukolsak Sakshuwong.

![Jitouch Modern trackpad settings](docs/images/settings-trackpad.png)

## Features inherited from Jitouch Modern

The original Jitouch's last release was in January 2023, and its issue tracker
has open reports from people whose Jitouch stopped working on Sonoma and Apple
Silicon Macs. This fork keeps Jitouch's gesture engine and your existing
settings, and rebuilds the app around it:

- **Native Apple Silicon app.** One menu-bar app replaces the old Preference
  Pane, so there's nothing to install in System Settings.
- **New settings window** in the style of System Settings, with gestures grouped
  by app, on/off switches, search, and an editor for adding gestures.
- **Previous Window action.** Switches to your most recently used window, like
  Alt-Tab on Windows. It also works between two windows of the same app, such as
  two Chrome windows, which ⌘-Tab can't do.
- **Works alongside macOS three-finger drag.** Optional protection keeps native
  dragging working; three-finger taps stay available.
- **Reliability fixes.** Recovers when macOS disables the event tap, releases
  simulated mouse buttons instead of leaving them stuck, avoids running each
  gesture twice after a restart, and no longer freezes for a second after wake.
- **Your settings carry over.** It reads the same preferences as the original
  Jitouch, so your gestures are already set up.
- **Emergency stop.** Press ⌃⌥⌘⎋ to pause all gestures at any time.

The upstream version was tested on an M1 Pro MacBook Pro with macOS 26. Built for macOS 13 or later. If
you try it on another Mac, please
[open an issue](https://github.com/kchang90/Jitouch/issues) to say how it went.

![Editing a gesture assignment](docs/images/settings-editor.png)

## Install

1. Download the [DMG installer](https://github.com/kchang90/Jitouch/releases/download/v2.84.0/Jitouch-Modern-2.84.0-arm64.dmg) or [App ZIP](https://github.com/kchang90/Jitouch/releases/download/v2.84.0/Jitouch-Modern-2.84.0-arm64-app.zip) from the [latest release](https://github.com/kchang90/Jitouch/releases/latest). A macOS `.app` is a folder, so the App download is compressed as a ZIP.
2. Open the DMG, or unzip the App ZIP, and drag **Jitouch Modern.app** into your **Applications** folder.
3. Open it. This build isn't notarized by Apple, so the first time macOS says it
   can't verify the app:
   1. Click **Done**.
   2. Open **System Settings › Privacy & Security**, scroll down, and click
      **Open Anyway** next to *"Jitouch Modern" was blocked*.
   3. Confirm with **Open Anyway** and your password.

   Or run this once in Terminal instead:
   ```sh
   xattr -dr com.apple.quarantine "/Applications/Jitouch Modern.app"
   ```
4. When asked, allow Jitouch Modern in **Accessibility** and **Input
   Monitoring**. Jitouch needs both to read the trackpad and perform actions.
   Then click **Retry** in Jitouch's General settings if gestures aren't active
   yet.
5. In **General**, turn on **Open at login**.

**Coming from the original Jitouch?** Turn it off first (System Settings ›
Jitouch, or remove the Jitouch Preference Pane). If both run at once, every
gesture happens twice.

## Uninstall

Choose **Quit Jitouch Modern** from the menu-bar icon and move the app to the
Trash. Your gesture settings stay in
`~/Library/Preferences/com.jitouch.Jitouch.plist`; delete that file to remove
them as well.

## Build from source

You only need Apple's Command Line Tools (`xcode-select --install`), not Xcode.

```sh
make            # build build/Jitouch Modern.app
make test       # run the unit tests
make install    # install to ~/Applications and open at login
make release    # build the release ZIP and DMG
```

See [BUILDING-CLT.md](BUILDING-CLT.md) and [MODERNIZATION.md](MODERNIZATION.md)
for details. The [release checklist](docs/发布流程.md) records the steps for future versions.

## Credits and license

Jitouch was created by Supasorn Suwajanakorn and Sukolsak Sakshuwong
([jitouch.com](https://www.jitouch.com/)) and later maintained by Aaron
Kollasch. This fork builds on their work.

Copyright (c) Supasorn Suwajanakorn and Sukolsak Sakshuwong. All rights reserved.
Modified work copyright (c) Aaron Kollasch. All rights reserved.
Modified work copyright (c) 2026 kitjub.

Licensed under the [GNU General Public License v3.0](LICENSE).
