#!/bin/sh
# Xcode Cloud: runs right after the clone, before the build.
# The build machine has no Flutter, no Pods/ and no ios/Flutter/Generated.xcconfig (not committed),
# so install the Flutter version pinned in .fvmrc and regenerate those files.
set -eu

cd "$CI_PRIMARY_REPOSITORY_PATH"

# Xcode Cloud only uses versions already in Package.resolved; Flutter adds plugin
# Swift packages (Firebase etc.) at build time, so allow it to resolve them.
defaults write com.apple.dt.Xcode IDEPackageOnlyUseVersionsFromResolvedFile -bool NO
defaults write com.apple.dt.Xcode IDEDisableAutomaticPackageResolution -bool NO

FLUTTER_VERSION=$(sed -n 's/.*"flutter": *"\([^"]*\)".*/\1/p' .fvmrc)
git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$HOME/flutter"
export PATH="$PATH:$HOME/flutter/bin"
flutter --disable-analytics >/dev/null 2>&1 || true
# The iOS project uses CocoaPods (Podfile.lock); Flutter's Swift Package Manager
# integration would try to add plugin packages to the Xcode project and fails on
# conflicting firebase-ios-sdk pins between plugins.
flutter config --no-enable-swift-package-manager
flutter precache --ios
flutter pub get

# The committed Podfile.lock pins Firebase pods lower than the Flutter plugins now
# need, and `flutter build --config-only` runs `pod install` itself, so drop the lock
# and refresh the specs repo first.
export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_CLEANUP=1
command -v pod >/dev/null 2>&1 || brew install cocoapods
rm -f ios/Podfile.lock
pod repo update

# Build number comes from Xcode Cloud (auto-incremented); the version name stays in pubspec.yaml.
flutter build ios --config-only --release --no-codesign --build-number="$CI_BUILD_NUMBER"

cd ios
# The committed Podfile.lock can lag behind pubspec.lock (e.g. Firebase pods pinned
# lower than the Flutter plugins now need); re-resolve when the lock no longer fits.
pod install --repo-update || { rm -f Podfile.lock; pod install --repo-update; }
