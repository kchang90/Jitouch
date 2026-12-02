# Changelog

[English](CHANGELOG.en.md) · [简体中文](CHANGELOG.md)

## 2.85.0 · 2026-12-02

- **Find the gesture that just closed a tab.** Open **Recent gestures** from the menu bar to see the time, app, gesture and action. For a three- or four-finger contact on the built-in trackpad, choose **That was accidental** and confirm. Similar contact positions and timing will be blocked for that assignment. There is no need to recreate the accident. Extra protection starts off for new configurations. An explicitly saved preference from an earlier version is respected. Recent events stay in memory on this Mac for three minutes. Saved rules can be paused or removed in **Try gestures**.
- **Try an assignment as soon as you save it.** Trackpad, Magic Mouse and drawing assignments share one practice list. A checkmark shows which binding matched. A refresh updates the time on a sample page. Tab switches, clipboard operations and window actions also have local previews.
- **Bind a single key or hold to talk.** Record Fn or a left or right modifier on its own. On a Mac mini keyboard without Fn, use **Choose key** or bind another single key that your input method accepts. For push-to-talk, bind a four-finger click to the voice shortcut and select **Hold key until I release**. Pressing sends key-down and lifting sends key-up. Existing tap bindings still send one complete shortcut.
- **Calibrate an angled Magic Trackpad by tapping.** Select the one-finger hold and right-tap assignment in **Try gestures**, then choose **Calibrate my tap**. Tap naturally three times and test both right and left before saving.
- **Share a reproducible problem.** Copy the version number from **General**. Under **Help & Diagnostics**, record a practice session and export its results.

Requires an Apple Silicon Mac running macOS 13 or later. Quit the previous version, open the DMG or unzip the App ZIP and drag **Jitouch Modern.app** to Applications. Automated tests cover key-down and release, practice isolation, assignment-specific protection and history expiry. Responses to simulated Fn in WeChat Input or Doubao, and recognition at a particular physical angle, still need verification with those apps and devices.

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
