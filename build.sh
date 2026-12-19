#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

app="build/SingKhmer.app"
folder="$HOME/Library/Input Methods"
installed="$folder/SingKhmer.app"

build() {
    swift build -c release --product SingKhmerIME
    bin="$(swift build -c release --show-bin-path)"
    mkdir -p build
    stage="$(mktemp -d build/stage.XXXXXX)"
    trap 'rm -rf "$stage"' EXIT
    bundle="$stage/SingKhmer.app"
    mkdir -p "$bundle/Contents/MacOS"
    cp "$bin/SingKhmerIME" "$bundle/Contents/MacOS/SingKhmer"
    cp -R Resources "$bundle/Contents/Resources"
    mv "$bundle/Contents/Resources/Info.plist" "$bundle/Contents/"
    cp LICENSE THIRD_PARTY.md "$bundle/Contents/Resources/"
    codesign --force --sign - "$bundle"
    codesign --verify --strict "$bundle"
    rm -rf "$app"
    mv "$bundle" "$app"
    echo "Built $PWD/$app"
}

case "${1:-build}" in
    build) build ;;
    test) swift test -c release ;;
    install)
        build
        mkdir -p "$folder"
        temp="$(mktemp -d "$folder/.SingKhmer.XXXXXX")"
        trap 'rm -rf "$stage" "$temp"' EXIT
        cp -R "$app" "$temp/SingKhmer.app"
        codesign --verify --strict "$temp/SingKhmer.app"
        if [[ -d "$installed" ]]; then
            pkill -x -u "$(id -u)" SingKhmer || true
            mv "$installed" "$temp/previous.app"
        fi
        if ! mv "$temp/SingKhmer.app" "$installed"; then
            if [[ -d "$temp/previous.app" ]]; then
                trap 'rm -rf "$stage"' EXIT
                mv "$temp/previous.app" "$installed"
            fi
            exit 1
        fi
        echo "Installed $installed"
        echo "First install? Log out and back in. Open System Settings > Keyboard > Text Input > Edit > +, then add Sing Khmer under Khmer."
        echo "In Keyboard settings, set Press Globe key to (or Press fn key to) to Change Input Source."
        ;;
    uninstall)
        if [[ -d "$installed" ]]; then
            pkill -x -u "$(id -u)" SingKhmer || true
            rm -rf "$installed"
        fi
        echo "Remove Sing Khmer from Keyboard > Text Input > Edit. Your personal words are preserved."
        ;;
    *) echo "Usage: ./build.sh [build|install|test|uninstall]" >&2; exit 1 ;;
esac
