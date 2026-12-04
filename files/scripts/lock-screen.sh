#!/usr/bin/env bash
# "Hello, <name>" above the password box on the login screen (Plasma Login Manager) and the lock screen.
# Both build their sign-in from KDE's shared QML module org.kde.breeze.components. Its qmldir "prefer"s the copy
# compiled into the plugin, so drop that line to make Qt load the files on disk, then patch UserDelegate.qml.
# Fails loudly if KDE's files change shape. The lock screen has kscreenlocker's built-in fallback if QML breaks.
set -euo pipefail
d=$(find /usr/lib64/qt6/qml /usr/lib/qt6/qml -type d -path '*/org/kde/breeze/components' -print -quit 2>/dev/null || true)
[[ -n $d && -f $d/qmldir && -f $d/UserDelegate.qml ]] || { echo "lock-screen: breeze components not found"; exit 1; }
sed -i '/^prefer /d' "$d/qmldir"
python3 - "$d/UserDelegate.qml" <<'PY'
import sys
p = sys.argv[1]; s = open(p, encoding='utf-8').read()
old = '        text: wrapper.name\n'
new = '        text: wrapper.isCurrent && wrapper.name ? "Hello, " + wrapper.name : wrapper.name // Mountain: Windows-style greeting\n'
assert s.count(old) == 1, f'UserDelegate.qml: expected 1 "text: wrapper.name", got {s.count(old)}'
open(p, 'w', encoding='utf-8', newline='').write(s.replace(old, new))
PY
# Windows-style clock and wrong password, in the same shared module (both screens): one clock format (a greeter
# without a locale gets US English, like the taskbar: "3:43 AM", "Friday, November 13"), and a failed sign-in shows
# "The password is incorrect. Try again." with an OK button in place of the password box until OK or a key press.
python3 - "$d" <<'PY'
import sys
d = sys.argv[1]
def patch(name, pairs):
    p = f'{d}/{name}'; s = open(p, encoding='utf-8').read()
    for old, new in pairs:
        assert s.count(old) == 1, f'{name}: expected 1 of {old!r}, got {s.count(old)}'
        s = s.replace(old, new)
    open(p, 'w', encoding='utf-8', newline='').write(s)
patch('Clock.qml', [
    ('    readonly property bool softwareRendering: GraphicsInfo.api === GraphicsInfo.Software\n',
     '    readonly property bool softwareRendering: GraphicsInfo.api === GraphicsInfo.Software\n'
     '    readonly property var mtLocale: Qt.locale().name === "C" ? Qt.locale("en_US") : Qt.locale() // Mountain: no locale = US English\n'),
    ('text: Qt.formatTime(timeSource.dateTime, Qt.locale(), Locale.ShortFormat)',
     'text: Qt.formatTime(timeSource.dateTime, root.mtLocale, Locale.ShortFormat)'),
    ('text: Qt.formatDate(timeSource.dateTime, Qt.locale(), Locale.LongFormat)',
     'text: Qt.formatDate(timeSource.dateTime, root.mtLocale, root.mtLocale.dateFormat(Locale.LongFormat).replace(/[,.]? *y+[.年]?/, "")) // Mountain: no year, as Windows'),
    ('trackSeconds: Qt.locale().timeFormat(Locale.ShortFormat)', 'trackSeconds: root.mtLocale.timeFormat(Locale.ShortFormat)'),
])
patch('SessionManagementScreen.qml', [
    ('    property real fontSize: Kirigami.Theme.defaultFont.pointSize + 2\n',
     '''    property real fontSize: Kirigami.Theme.defaultFont.pointSize + 2

    // Mountain: Windows-style wrong password. Latched on the screens' own (translated) failure text, so the 3 s
    // auto-clear of that text does not hide it; OK, Enter, a click on the user or the first typed key dismisses it.
    property bool mtWrongPassword: false
    property Item mtLastFocus: null
    function mtIsFailure(t) {
        return [i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:status", "Unlocking failed"),
                i18nd("plasma_login", "Login Failed"), i18nd("plasma-desktop-sddm-theme", "Login Failed")]
            .some(m => m && t.includes(m));
    }
    function mtShowWrong() {
        mtWrongPassword = true;
        Qt.callLater(() => { // after the screens refocus their password box
            const f = root.Window.activeFocusItem;
            if (f && f !== mtOk) mtLastFocus = f;
            mtOk.forceActiveFocus();
        });
    }
    function mtDismiss(ch) {
        mtWrongPassword = false;
        const f = mtLastFocus;
        if (!f) return;
        f.forceActiveFocus();
        if (ch && f.insert) {
            if (f.selectedText) f.remove(f.selectionStart, f.selectionEnd);
            f.insert(f.cursorPosition, ch);
        }
    }
    onUserSelected: mtWrongPassword = false
'''),
    ('        bounceAnimation.start();\n',
     '        bounceAnimation.start();\n        if (mtIsFailure(notificationsLabel.text)) mtShowWrong(); // Mountain: the same failure again\n'),
    ('            font.italic: true\n',
     '            font.italic: true\n            visible: !root.mtWrongPassword\n            onTextChanged: if (root.mtIsFailure(text)) root.mtShowWrong()\n'),
    ('                id: innerLayout\n', '                id: innerLayout\n                visible: !root.mtWrongPassword\n'),
    ('        ColumnLayout {\n            Layout.minimumHeight: implicitHeight\n',
     '''        ColumnLayout { // Mountain: wrong password message
            visible: root.mtWrongPassword
            Layout.maximumWidth: Kirigami.Units.gridUnit * 26 // v7.7: one line (16 broke it as "Try / again.")
            Layout.alignment: Qt.AlignHCenter
            Layout.fillWidth: true
            spacing: Kirigami.Units.largeSpacing
            PlasmaComponents3.Label {
                text: "The password is incorrect. Try again."
                font.pointSize: root.fontSize
                textFormat: Text.PlainText
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
                Layout.fillWidth: true
                Accessible.role: Accessible.AlertMessage
            }
            PlasmaComponents3.Button {
                id: mtOk
                text: "OK"
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: Kirigami.Units.gridUnit * 6
                onClicked: root.mtDismiss("")
                Keys.onReturnPressed: clicked()
                Keys.onEnterPressed: clicked()
                Keys.onPressed: event => { // typing again goes straight into the password box
                    if (event.text.length === 1 && event.text.charCodeAt(0) > 32) {
                        root.mtDismiss(event.text);
                        event.accepted = true;
                    }
                }
            }
        }
        ColumnLayout {
            Layout.minimumHeight: implicitHeight
'''),
])
PY
# Windows-style power button at the bottom right of both screens: one icon with a menu of the screen's own actions
# (Sleep, Restart, Shut down...). KDE's centred row of big buttons stays in place, invisible, so its actions still run.
python3 - "$d/SessionManagementScreen.qml" <<'PY'
import sys
p = sys.argv[1]; s = open(p, encoding='utf-8').read()
pairs = [
    ('    property alias actionItemsVisible: actionItemsLayout.visible\n',
     """    property alias actionItemsVisible: actionItemsLayout.visible

    // Mountain: the actions as a power menu at the bottom right of the screen, as Windows
    // v7.7: no "Other..." (sign in as an unlisted user): Windows' power menu is Sleep, Shut down, Restart only
    readonly property var mtActions: Array.from(actionItemsLayout.children).filter(b => b.visible && b.text && !/^(Other|Друг)/.test(b.text.replace(/&/g, "")))
    PlasmaComponents3.ToolButton {
        id: mtPower
        parent: root.Window.window ? root.Window.window.contentItem : root
        z: 1000
        visible: root.visible && root.actionItemsVisible && root.mtActions.length > 0
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Kirigami.Units.gridUnit * 2
        icon.name: "system-shutdown"
        icon.width: Kirigami.Units.iconSizes.medium
        icon.height: Kirigami.Units.iconSizes.medium
        display: PlasmaComponents3.AbstractButton.IconOnly
        text: "Power"
        Accessible.name: text
        PlasmaComponents3.ToolTip.text: text
        PlasmaComponents3.ToolTip.visible: hovered && !mtMenu.visible // the tooltip otherwise stays behind the open menu as a ghost box
        focusPolicy: Qt.TabFocus // reachable with Tab; a click leaves typing in the password box
        onClicked: mtMenu.open()
    }
    PlasmaComponents3.Menu {
        id: mtMenu
        parent: mtPower
        x: mtPower.width - width
        y: -height - Kirigami.Units.smallSpacing
        onClosed: root.forceActiveFocus() // back to the password box, as Windows
        Instantiator {
            model: root.mtActions
            delegate: PlasmaComponents3.MenuItem {
                required property var modelData
                text: modelData.text.replace(/&(?!&)/g, "")
                icon.name: modelData.icon.name
                onTriggered: modelData.clicked()
            }
            onObjectAdded: (index, object) => mtMenu.insertItem(index, object)
            onObjectRemoved: (index, object) => mtMenu.removeItem(object)
        }
    }
    // v7.7: the sign-in screen's own live blur (plasma-login-wallpaper, compiled in) leaves a light band along the top and
    // bottom edges (screen rows 0-15 at 183 over a picture at 46). Show Mountain's already-blurred picture, the same file the
    // greeter loads, under the sign-in UI instead. Sign-in screen only: the lock screen has no band.
    // shortcut: it covers a sign-in wallpaper the user picks in Settings; read the greeter's Image= setting if that is ever offered
    Loader {
        parent: root.Window.window ? root.Window.window.contentItem : root
        anchors.fill: parent
        z: -1
        active: root.visible && Qt.application.name === "plasma-login-greeter"
        sourceComponent: Image {
            source: "file:///usr/share/mountain/wallpaper.png"
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: width
            asynchronous: false
        }
    }
"""),
    ("""        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitHeight: actionItemsLayout.implicitHeight
            implicitWidth: actionItemsLayout.implicitWidth
""",
     """        Item { // Mountain: KDE's row stays for its actions only; the power menu at the bottom right shows them
            Layout.alignment: Qt.AlignHCenter
            implicitHeight: 0
            implicitWidth: 0
            opacity: 0
            enabled: false
"""),
]
for old, new in pairs:
    assert s.count(old) == 1, f'SessionManagementScreen.qml: expected 1 of {old!r}, got {s.count(old)}'
    s = s.replace(old, new)
open(p, 'w', encoding='utf-8', newline='').write(s)
PY
grep -q 'id: mtPower' "$d/SessionManagementScreen.qml"
grep -q 'plasma-login-greeter' "$d/SessionManagementScreen.qml" # sign-in: our blurred picture over the greeter's banded blur
grep -q '"Hello, "' "$d/UserDelegate.qml"
grep -q 'The password is incorrect. Try again.' "$d/SessionManagementScreen.qml"
grep -q 'mtLocale' "$d/Clock.qml"
! grep -q '^prefer ' "$d/qmldir"
# Lock screen says "Virtual Keyboard" where the sign-in screen (plasma-workspace Footer.qml) says "Show/Hide On-Screen
# Keyboard": use the sign-in screen's strings (same catalog, so translated alike).
l=/usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen/LockScreenUi.qml
python3 - "$l" <<'PY'
import sys
p = sys.argv[1]; s = open(p, encoding='utf-8').read()
old = 'text: i18ndc("plasma_shell_org.kde.plasma.desktop", "Button to show/hide virtual keyboard", "Virtual Keyboard")'
new = ('text: Qt.inputMethod.visible ? i18ndc("plasmashellprivateplugin", "@action:button", "Hide On-Screen Keyboard")'
       ' : i18ndc("plasmashellprivateplugin", "@action:button", "Show On-Screen Keyboard")')
assert s.count(old) == 1, f'LockScreenUi.qml: expected 1 "Virtual Keyboard" button, got {s.count(old)}'
open(p, 'w', encoding='utf-8', newline='').write(s.replace(old, new))
PY
grep -q '"Show On-Screen Keyboard"' "$l"
# the sign-in screen runs with the system locale: without one Qt shows 24 h and day-first dates (the installer's choice still wins)
[[ -s /etc/locale.conf ]] || echo 'LANG=en_US.UTF-8' > /etc/locale.conf
echo "lock-screen: greeting patched in $d"
