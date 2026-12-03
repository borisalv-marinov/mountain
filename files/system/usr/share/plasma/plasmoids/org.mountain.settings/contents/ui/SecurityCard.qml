import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

// One Windows Security style tile: icon, title, status (dot + words, never colour alone), details, one-click fixes.
GlassCard {
    id: card
    property string iconName: ""
    property string title: ""
    property int level: 0 // 0 good, 1 recommended, 2 needed
    property string details: ""
    property string details2: ""
    property string tech: "" // technical names, shown only under i18n("Details")
    property bool showTech: false
    property alias buttons: row.data // the one-click fixes: buttons: [ GlassButton {...} ]
    padding: 16
    Accessible.role: Accessible.Grouping
    Accessible.name: title + ": " + status.text

    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        Kirigami.Icon {
            Layout.preferredWidth: 32
            Layout.preferredHeight: 32
            Layout.alignment: Qt.AlignTop
            source: card.iconName + "-symbolic"; fallback: card.iconName
            isMask: true // monochrome, like every other icon on the page
            color: Kirigami.Theme.textColor
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4
            GText {
                Layout.fillWidth: true
                text: card.title
                font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.15
                font.weight: Font.DemiBold
            }
            RowLayout {
                spacing: 6
                Rectangle {
                    width: 10; height: 10; radius: 5
                    color: card.level === 0 ? "#3FB950" : (card.level === 1 ? "#E3B341" : "#FF6A60")
                }
                GText {
                    id: status
                    text: card.level === 0 ? i18n("No action needed") : (card.level === 1 ? i18n("Action recommended") : i18n("Action needed"))
                    color: card.level === 0 ? "#7EE2A8" : (card.level === 1 ? "#F2CC60" : "#FF9B94") // all >= 6:1 on the card
                }
            }
            GText {
                Layout.fillWidth: true
                text: card.details.replace(/: (\d)/g, ": $1") // "In quarantine: 0" never leaves the 0 alone on the next line (translations too)
                dim: true
                wrapMode: Text.WordWrap
                elide: Text.ElideNone
            }
            GText {
                Layout.fillWidth: true
                visible: card.details2 !== ""
                text: card.details2.replace(/: (\d)/g, ": $1")
                dim: true
                wrapMode: Text.WordWrap
                elide: Text.ElideNone
            }
            QQC2.AbstractButton {
                id: techLink
                visible: card.tech !== ""
                hoverEnabled: true
                activeFocusOnTab: true
                text: card.showTech ? i18n("Hide details") : i18n("Details")
                Accessible.name: i18n("%1 for %2", text, card.title)
                onClicked: card.showTech = !card.showTech
                Keys.onReturnPressed: clicked()
                contentItem: GText {
                    text: techLink.text
                    color: app.accent
                    font.underline: techLink.hovered || techLink.visualFocus
                }
            }
            GText {
                Layout.fillWidth: true
                visible: card.showTech && card.tech !== ""
                text: card.tech
                dim: true
                wrapMode: Text.WordWrap
                elide: Text.ElideNone
                font.pointSize: Kirigami.Theme.smallFont.pointSize
            }
            Flow {
                id: row
                Layout.fillWidth: true
                Layout.topMargin: 6
                spacing: 8
            }
        }
    }
}
