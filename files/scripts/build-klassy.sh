#!/usr/bin/env bash
# Runs in a throw-away build stage, never in the image: compiles the Klassy window decoration (GPL, github.com/paulmcauley/klassy)
# from ONE pinned commit (tag v6.7.3), so no third-party package repository is added to Mountain. Output: /out, copied in by common.yml.
set -euo pipefail
COMMIT=ab86a63360ec08cd020d23a183863444af29a363
dnf -y install git cmake gcc-c++ extra-cmake-modules gettext \
  "cmake(KDecoration3)" "cmake(KF6ColorScheme)" "cmake(KF6Config)" "cmake(KF6CoreAddons)" "cmake(KF6FrameworkIntegration)" \
  "cmake(KF6GuiAddons)" "cmake(KF6I18n)" "cmake(KF6IconThemes)" "cmake(KF6KCMUtils)" "cmake(KF6WindowSystem)" \
  "cmake(Qt6Core)" "cmake(Qt6DBus)" "cmake(Qt6Quick)" "cmake(Qt6Svg)" "cmake(Qt6Widgets)" "cmake(Qt6Xml)"
git init -q /src && cd /src
git fetch -q --depth 1 https://github.com/paulmcauley/klassy "$COMMIT"
git checkout -q FETCH_HEAD
[[ $(git rev-parse HEAD) == "$COMMIT" ]]
cmake -S . -B build -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF -DBUILD_QT5=OFF -DKDE_INSTALL_USE_QT_SYS_PATHS=ON
cmake --build build -j"$(nproc)"
DESTDIR=/out cmake --install build
find /out/usr/share/applications -iname '*klassy*' -delete # no extra "Klassy Settings" app in Start
# GPL: the licence text travels with the binaries
mkdir -p /out/usr/share/licenses/klassy && cp -r LICENSES/. /out/usr/share/licenses/klassy/
find /out -name 'org.kde.klassy*.so' | grep -q . # the decoration plugin really was built
