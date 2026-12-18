# EdgeGuard for macOS

EdgeGuard is a free, open-source macOS menu bar app that stops the **ChatGPT Desktop sidebar from opening on hover** when you move your pointer to a left-side Dock.

**[Download EdgeGuard for macOS](https://github.com/xmili233/EdgeGuard/releases/latest/download/EdgeGuard-macOS.zip)** · macOS 14 or later · Apple silicon and Intel · [Signed and notarized](https://github.com/xmili233/EdgeGuard/releases/latest)

## Why does the ChatGPT sidebar reopen after I collapse it?

Collapsing the sidebar leaves a hover area along the left edge of the ChatGPT window. When you move your mouse left to launch another app from the Dock, you cross that area. **The sidebar can pop out before you click the Dock icon.** Sometimes it [gets stuck open](https://community.openai.com/t/add-toggle-in-app-settings-to-turn-on-off-left-sidebar-auto-open-and-hide/1390178) and covers your conversation even after you switch apps.

## How do I stop the sidebar from opening on hover?

1. Unzip the download, drag **EdgeGuard.app** to **Applications**, and open it.
2. Collapse the ChatGPT sidebar with the toolbar button or **⌘⇧S**. Move your pointer toward the Dock to check that the sidebar stays closed.
3. If it still opens, click the shield in the menu bar, turn on **Show Protected Area**, and increase **Protected Width** from 16 to 24 points.

The sidebar button and shortcut still work. For automatic startup, choose **Launch with ChatGPT** in the shield menu.

## How does EdgeGuard work?

EdgeGuard places a narrow, nearly invisible [macOS panel](Sources/EdgeGuard.swift) over the left edge of the frontmost ChatGPT window. The panel receives the hover events and follows the window as it moves or resizes. It stays below the Dock and any windows in front of ChatGPT.

The panel also intercepts clicks and scrolling along that edge. **Hold Option** to temporarily let them through.

EdgeGuard leaves ChatGPT unchanged and needs no Accessibility or Screen Recording permissions.

<details>
<summary>Build from source with Swift 6</summary>

```sh
git clone https://github.com/xmili233/EdgeGuard.git
cd EdgeGuard
./build.sh
open -R .build/EdgeGuard.app
```

</details>
