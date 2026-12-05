#!/usr/bin/env bash
# v7.7 (problem list #42): Alt+Tab like Windows 11: a small app icon and the window title above each preview, no big
# icon drawn over the preview picture. Patches KWin's own switcher (thumbnail_grid, Plasma's default) so it always matches
# the installed KWin; every change must match exactly once, else the build fails (never a half-patched switcher).
set -euo pipefail
f=/usr/share/kwin/tabbox/thumbnail_grid/contents/ui/main.qml
[[ -f $f ]] || { echo "alttab: $f missing"; exit 1; }
python3 - "$f" <<'PY'
import re, sys
p = sys.argv[1]; s = open(p, encoding="utf-8").read()
def sub(pat, rep, what):
    global s
    s, n = re.subn(pat, rep, s, flags=re.S)
    if n != 1: sys.exit(f"alttab: {what}: matched {n} times")
# 1. the big icon over the bottom of the preview goes
sub(r"\n\s*Kirigami\.Icon \{\s*anchors\.horizontalCenter: parent\.horizontalCenter\s*anchors\.verticalCenter: parent\.bottom.*?source: model\.icon\s*\}", "", "overlay icon")
# 2. the centred title under the preview goes ...
sub(r"\n\s*PlasmaComponents3\.Label \{\s*Layout\.fillWidth: true\s*text: model\.caption\s*horizontalAlignment: Text\.AlignHCenter.*?elide: Text\.ElideRight\s*\}", "", "title under the preview")
# 3. ... and comes back above it, after a small icon, left-aligned
sub(r"(\n([ \t]*)// KWin\.WindowThumbnail needs a container)",
    r"\n\2RowLayout { // Mountain: icon and title above the preview, like Windows 11"
    r"\n\2    Layout.fillWidth: true"
    r"\n\2    spacing: Kirigami.Units.smallSpacing"
    r"\n\2    Kirigami.Icon { source: model.icon; Layout.preferredWidth: Kirigami.Units.iconSizes.small; Layout.preferredHeight: Kirigami.Units.iconSizes.small }"
    r"\n\2    PlasmaComponents3.Label { Layout.fillWidth: true; text: model.caption; textFormat: Text.PlainText; elide: Text.ElideRight; verticalAlignment: Text.AlignVCenter }"
    r"\n\2    PlasmaComponents3.ToolButton { // Mountain: the close button on the title row (Windows 11), not over the preview"
    r"\n\2        id: closeButton"
    r"\n\2        Layout.preferredWidth: Kirigami.Units.iconSizes.small + Kirigami.Units.smallSpacing * 2"
    r"\n\2        Layout.preferredHeight: Layout.preferredWidth"
    r"\n\2        // always in the row, faded out when not offered: a shown/hidden button changed the row height (titles 2 px apart)"
    r"\n\2        readonly property bool shown: model.closeable && typeof tabBox.model.close !== 'undefined' && (thumbnailGridItem.containsMouse || closeButton.hovered || thumbnailGridItem.focus || Kirigami.Settings.tabletMode || Kirigami.Settings.hasTransientTouchInput)"
    r"\n\2        opacity: shown ? 1 : 0"
    r"\n\2        enabled: shown"
    r"\n\2        icon.name: 'window-close-symbolic'"
    r"\n\2        onClicked: tabBox.model.close(index)"
    r"\n\2    }"
    r"\n\2}\1", "title row")
# 4. KWin's own close button, anchored over the preview's top-right corner, goes (its copy is on the title row above)
sub(r"\n\s*PlasmaComponents3\.Button \{\s*id: closeButton.*?tabBox\.model\.close\(index\);\s*\}\s*\}", "", "close button over the preview")
open(p, "w", encoding="utf-8").write(s)
PY
grep -q 'Mountain: icon and title above the preview' "$f"
! grep -q 'anchors.verticalCenter: parent.bottom' "$f"
[[ $(grep -c 'id: closeButton' "$f") == 1 ]] # exactly one close button: on the title row
