# Changelog

[English](CHANGELOG.en.md) · [简体中文](CHANGELOG.md)

## 2.85.0 · 2026-12-02

Version 2.85.0 adds a three-minute gesture history and a practice window. You can look up an accidental gesture or try an assignment you just saved.

### Fixes and changes

- **Accidental multi-finger gestures on MacBook.** Open **Recent gestures** from the menu bar and mark a three- or four-finger touch as accidental. This blocks similar touches for that assignment. Extra protection is off by default for new configurations. Upgrades keep your saved setting.
- **Checking a new assignment.** **Try gestures** lists your trackpad, Magic Mouse and drawing assignments. A checkmark identifies the one that matched, and the preview shows the result.
- **Voice shortcuts released too early.** A four-finger click can now hold the voice key down until you release the trackpad. You can also bind Fn or either Option key on its own. Use **Choose key** to select Fn on a keyboard that lacks it.
- **Missed right taps on an angled Magic Trackpad.** In **Try gestures**, tap three times with your hand in its usual position, then test a left and a right tap before saving the calibration.

You can now copy the version number from **General** and export a gesture test from **Help & Diagnostics**.

### Screenshots

**An accidental tab close in Safari.** The first row shows the four-finger click that closed the tab. Choose **That was accidental** on that row to add a rule.

![Recent gestures showing the four-finger click in Safari](docs/images/recent-en.png)

**Testing a three-finger tap assigned to Refresh.** The checkmark identifies the gesture, and the sample page shows when it refreshed.

![Try gestures showing a matched three-finger tap and the refresh time](docs/images/practice-en.png)

### Download

Requires Apple Silicon and macOS 13 or later. Simulated Fn has not been verified with WeChat Input or Doubao.

[DMG](https://github.com/kchang90/Jitouch/releases/download/v2.85.0/Jitouch-Modern-2.85.0-arm64.dmg) · [App ZIP](https://github.com/kchang90/Jitouch/releases/download/v2.85.0/Jitouch-Modern-2.85.0-arm64-app.zip)

## 2.84.0 · 2026-11-29

Compared with 2.83.2, this version restored visual gesture previews and added Chinese localization.

- Click a gesture icon to see how to perform it. The trackpad, Magic Mouse and drawing catalogs include 93 previews.
- The same app follows the Mac’s preferred language and supports Simplified Chinese, Traditional Chinese and English.
- Re-record shortcuts to capture modifier side and press order. For example, a binding for left Option plus backslash can retain that exact sequence and leave the current window focused.
- The built-in trackpad gained an optional filter for edge contact followed by a three- or four-finger tap or click. This version enabled it by default.
- Recognition of light or repeated one-finger hold and right-tap gestures improved on Magic Trackpad. A manual angle control accommodated a tilted hand position.

Built and tested on Apple Silicon. Voice activation in specific input methods and recognition across physical trackpad angles require device testing.

[DMG](https://github.com/kchang90/Jitouch/releases/download/v2.84.0/Jitouch-Modern-2.84.0-arm64.dmg) · [App ZIP](https://github.com/kchang90/Jitouch/releases/download/v2.84.0/Jitouch-Modern-2.84.0-arm64-app.zip)

Original Jitouch by [Supasorn Suwajanakorn and Sukolsak Sakshuwong](https://github.com/sukolsak/jitouch), continued by the [JitouchApp community](https://github.com/JitouchApp/Jitouch). This edition by [kchang90](https://github.com/kchang90/Jitouch) builds on [kitjub/Jitouch v2.83.2](https://github.com/kitjub/Jitouch/tree/v2.83.2) under [GPL-3.0](https://github.com/kchang90/Jitouch/blob/v2.85.0/LICENSE).
