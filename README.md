# EdgeGuard

Keep the ChatGPT Desktop sidebar closed when your pointer crosses the left edge of the window on macOS. You can still open it with the sidebar button or **⌘⇧S**.

## Install

Requires macOS 14 or later and Swift 6.

```sh
git clone https://github.com/xmili233/EdgeGuard.git
cd EdgeGuard
./build.sh
open -R .build/EdgeGuard.app
```

Drag **EdgeGuard** to Applications and open it. Click the shield in the menu bar to adjust the protected width or enable **Launch with ChatGPT**.

The narrow strip along the left edge also blocks clicks and scrolling. Hold **Option** to temporarily let them through.
