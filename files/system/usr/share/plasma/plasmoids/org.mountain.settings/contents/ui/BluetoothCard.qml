import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.bluezqt as BluezQt

// Home "Bluetooth devices" card. Loaded through a Loader so a missing bluez-qt module only hides it.
GlassCard {
    id: bt
    readonly property bool hasAdapter: BluezQt.Manager.adapters.length > 0
    readonly property bool btOn: BluezQt.Manager.bluetoothOperational && !BluezQt.Manager.bluetoothBlocked
    padding: 6

    // Same as the Plasma Bluetooth applet (bluedevil applet main.qml setBluetoothEnabled).
    function setEnabled(enable) {
        BluezQt.Manager.bluetoothBlocked = !enable;
        BluezQt.Manager.adapters.forEach(adapter => {
            adapter.powered = enable;
        });
    }

    CardHeader { title: i18n("Bluetooth devices"); subtitle: i18n("Manage, add, and remove devices") }

    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 20
        Layout.rightMargin: 18
        Layout.preferredHeight: 56
        spacing: 14
        Kirigami.Icon {
            Layout.preferredWidth: 24
            Layout.preferredHeight: 24
            source: "preferences-system-bluetooth-symbolic"; fallback: "preferences-system-bluetooth"; isMask: true; color: Kirigami.Theme.textColor
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            GText { Layout.fillWidth: true; text: i18n("Bluetooth") }
            GText {
                Layout.fillWidth: true
                dim: true
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                text: !bt.hasAdapter ? i18n("No Bluetooth adapter")
                    : (bt.btOn && BluezQt.Manager.usableAdapter ? i18n("Discoverable as \"%1\"", BluezQt.Manager.usableAdapter.name) : i18n("Off"))
            }
        }
        GText {
            visible: bt.hasAdapter
            text: bt.btOn ? i18n("On") : i18n("Off")
        }
        PillSwitch {
            visible: bt.hasAdapter
            text: i18n("Bluetooth")
            checked: bt.btOn
            onClicked: bt.setEnabled(!bt.btOn)
        }
    }

    BluezQt.DevicesModel {
        id: devicesModel
    }

    Repeater {
        model: bt.hasAdapter ? devicesModel : null
        delegate: RowLayout {
            // role names are capitalised (Name, Connected...), so read them through `model`
            id: devRow
            required property var model
            required property int index
            visible: devRow.model.Paired && devRow.index < 6
            Layout.fillWidth: true
            Layout.leftMargin: 20
            Layout.rightMargin: 18
            Layout.preferredHeight: 52
            spacing: 14
            Kirigami.Icon {
                Layout.preferredWidth: 24
                Layout.preferredHeight: 24
                source: (devRow.model.Icon || "preferences-system-bluetooth") + "-symbolic"; fallback: devRow.model.Icon || "preferences-system-bluetooth"; isMask: true; color: Kirigami.Theme.textColor
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                GText { Layout.fillWidth: true; text: devRow.model.Name }
                GText {
                    Layout.fillWidth: true
                    text: devRow.model.Connected ? i18n("Connected") : i18n("Not connected")
                    color: devRow.model.Connected ? app.accent : app.textDim
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                }
            }
        }
    }

    GridLayout { // label and button side by side on a wide card; stacked on the narrow Home card, where Bulgarian was cut ("Всички устрой…")
        columns: width >= 480 ? 2 : 1
        columnSpacing: 8
        Layout.fillWidth: true
        Layout.leftMargin: 8
        Layout.rightMargin: 14
        Layout.bottomMargin: 6
        rowSpacing: 4
        SettingRow {
            text: i18n("View all devices")
            chevron: false
            onClicked: app.page = "bluetooth"
        }
        GlassButton {
            text: i18n("Add device")
            Layout.leftMargin: 20 // in line with the row text above (SettingRow: 6 px + 14 px spacing)
            enabled: bt.hasAdapter
            opacity: enabled ? 1 : 0.5
            onClicked: app.page = "bluetooth"
        }
    }
}
