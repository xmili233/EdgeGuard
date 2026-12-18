# EdgeGuard

Keep the ChatGPT Desktop sidebar closed when you reach for the Dock on the left side of your screen.

**[Download EdgeGuard for macOS](https://github.com/xmili233/EdgeGuard/releases/latest/download/EdgeGuard-macOS.zip)** · ZIP · macOS 14 or later · Apple silicon and Intel

## The problem

You collapse the sidebar in ChatGPT Desktop. Then you move your pointer left to open another app from the macOS Dock. **The sidebar pops back out before you even click the Dock icon.** Sometimes it gets stuck open, covering your conversation even after you’ve moved the pointer away and switched apps.

Even with the sidebar collapsed, ChatGPT still responds to hovering along the window’s left edge. That puts the trigger directly in the path to the Dock.

## How EdgeGuard works

EdgeGuard is a macOS menu bar app. It places a narrow, nearly invisible [panel](Sources/EdgeGuard.swift) over that area. As your pointer moves toward the Dock, the panel receives the hover events that would otherwise reopen the sidebar.

The panel follows the ChatGPT window as it moves or resizes. It sits directly above ChatGPT, so the Dock and other windows in front remain clickable. You can still open the sidebar with the toolbar button or **⌘⇧S**.

The protected strip (16 points wide by default) also blocks clicks and scrolling. Hold **Option** to temporarily let them through.

## Install

Unzip the download, drag **EdgeGuard.app** to **Applications**, and open it. Click the shield in the menu bar to adjust the protected width or enable **Launch with ChatGPT**.

<details>
<summary>Build from source with Swift 6</summary>

```sh
git clone https://github.com/xmili233/EdgeGuard.git
cd EdgeGuard
./build.sh
open -R .build/EdgeGuard.app
```

</details>
