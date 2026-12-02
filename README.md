# Jitouch Modern

**语言 / Language:** [简体中文](README.zh-Hans.md) · [English](README.md)

适用于 Apple 芯片 Mac 的触控板与妙控鼠标手势工具。可用手势切换窗口、执行快捷键等；设置界面会按系统语言显示中文或英文。当前版本为 **2.85.0**。查看[完整中文说明](README.zh-Hans.md)，或从 [Release 下载 DMG 安装包](https://github.com/kchang90/Jitouch/releases/download/v2.85.0/Jitouch-Modern-2.85.0-arm64.dmg) / [App 压缩包](https://github.com/kchang90/Jitouch/releases/download/v2.85.0/Jitouch-Modern-2.85.0-arm64-app.zip)。

**More gestures for your Mac.** Use your MacBook trackpad, Magic Trackpad or
Magic Mouse to switch browser tabs, manage windows and run commands with one hand.

**Version 2.85.0** follows the macOS preferred language (Simplified Chinese, Traditional Chinese or English, with English as the fallback). Review the last three minutes of gesture activations, practice assignments in a sample window and bind a click to hold a voice shortcut. [Release notes and examples](CHANGELOG.en.md)

## What the original Jitouch does

[Jitouch 2](https://www.jitouch.com/) was created by Supasorn Suwajanakorn and
Sukolsak Sakshuwong. The original app expanded macOS gestures for the MacBook
trackpad, Magic Trackpad and Magic Mouse. Its core features remain the starting
point of this fork:

- **Browser and window gestures:** switch, open, refresh or close tabs; close or
  minimize windows; and move between Spaces.
- **Window control and extra clicks:** move or resize a window, maximize it or
  place it on either side of the screen, and assign a middle click.
- **Actions you choose:** assign a different action to each gesture, including
  app-specific actions and keyboard shortcuts.
- **Drawing gestures:** draw a letter or a short direction on the trackpad to
  run an action without reaching for the keyboard.

See the original guides for [trackpad](https://www.jitouch.com/index.php?page=trackpad),
[Magic Mouse](https://www.jitouch.com/index.php?page=magicmouse) and
[drawing gestures](https://www.jitouch.com/index.php?page=characters).

## What Modern and this edition add

This community edition is maintained by [kchang90](https://github.com/kchang90).
It is based directly on [kitjub/Jitouch v2.83.2](https://github.com/kitjub/Jitouch/tree/v2.83.2),
which modernized [Aaron Kollasch’s community fork](https://github.com/JitouchApp/Jitouch)
of [the original Jitouch](https://github.com/sukolsak/jitouch). Modern keeps the
gesture engine and existing preferences while rebuilding the settings app:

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

## Try your gestures

- After an accidental multi-finger gesture on the built-in trackpad, open **Recent gestures** from the menu bar. Find the time, app and action, choose **That was accidental** and confirm. Similar touches will be blocked for that assignment. Extra protection is off by default. Recent events stay in memory for three minutes.
- Open **Try gestures** in Settings to see which trackpad, mouse or drawing assignment matched. For example, a refresh updates the sample page, and switching tabs changes the selected tab. Use this window to pause or remove a saved rule.
- For push-to-talk, bind a four-finger click to a single key or chord and enable **Hold key until I release**. On a keyboard without Fn, **Choose key** lets you select the key configured in your input method.
- If a one-finger hold and right tap misses on a tilted Magic Trackpad, select the assignment in **Try gestures** and choose **Calibrate my tap**.

## Screenshots

**Recent gestures.** The Safari entry shows which four-finger click closed a tab and where to mark the touch as accidental.

![Recent gestures with the accidental four-finger click in Safari](docs/images/recent-en.png)

**Try gestures.** The checkmark and refresh time show which assignment matched and what it did to the sample page.

![Three-finger tap matched the Refresh assignment](docs/images/practice-en.png)

**Trackpad gestures in English:** browse assignments and choose actions for
individual gestures. The image shows the Modern settings layout.

![English trackpad settings and gesture assignments](docs/images/settings-trackpad.png)

**Trackpad gestures in Simplified Chinese:** the 2.84.0 interface also
shows accidental-touch protection and the Magic Trackpad tap-angle control.

![Simplified Chinese trackpad settings with gesture assignments](docs/images/settings-trackpad-zh-Hans.png)

**Assignment editor:** bind a gesture to an action or keyboard shortcut.

![Editing a gesture assignment](docs/images/settings-editor.png)

## Install

1. Download the [DMG installer](https://github.com/kchang90/Jitouch/releases/download/v2.85.0/Jitouch-Modern-2.85.0-arm64.dmg) or [App ZIP](https://github.com/kchang90/Jitouch/releases/download/v2.85.0/Jitouch-Modern-2.85.0-arm64-app.zip) from the [latest release](https://github.com/kchang90/Jitouch/releases/latest). A macOS `.app` is a folder, so the App download is compressed as a ZIP.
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
