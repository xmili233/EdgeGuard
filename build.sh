#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"
root="$(pwd -P)"
build="$root/.build"
app="$build/EdgeGuard.app"
contents="$app/Contents"
agent=local.edgeguard.follow
min_os=$(/usr/bin/plutil -extract LSMinimumSystemVersion raw Resources/Info.plist)
swift_flags=(-swift-version 6 -O -module-cache-path "$build/ModuleCache" -target "$(uname -m)-apple-macos$min_os")

plutil -lint Resources/Info.plist "Resources/$agent.plist"
mkdir -p "$contents"/{MacOS,Helpers,Resources,Library/LaunchAgents}
cp Resources/Info.plist "$contents/"
cp "Resources/$agent.plist" "$contents/Library/LaunchAgents/"

xcrun swiftc "${swift_flags[@]}" Tools/AppIcon.swift -o "$build/DrawIcon"
(
    cd "$build"
    ./DrawIcon
    iconutil --convert icns EdgeGuard.iconset --output "$contents/Resources/EdgeGuard.icns"
)
xcrun swiftc "${swift_flags[@]}" Sources/EdgeGuardWatcher.swift -o "$contents/Helpers/EdgeGuardWatcher"
xcrun swiftc "${swift_flags[@]}" Sources/EdgeGuard.swift -o "$contents/MacOS/EdgeGuard"
codesign --force --sign - --identifier "$agent" "$contents/Helpers/EdgeGuardWatcher"
codesign --force --sign - "$app"
codesign --verify --strict --deep --verbose=1 "$app"
printf 'Built %s\n' "$app"
