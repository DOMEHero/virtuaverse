import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Basic

Rectangle {
    id: root

    width: 1920
    height: 1080
    color: "#080610"
    clip: true

    property int selectedIndex: Math.max(0, userModel.lastIndex)
    readonly property int accountCount: accounts.count
    readonly property int currentIndex: Math.min(selectedIndex, accountCount - 1)
    readonly property var currentAccount: accountAt(currentIndex)
    property bool signingIn: false
    property bool loginPending: false
    property string loginError: ""

    function accountAt(index) {
        // Reading count makes bindings update when SDDM populates the model.
        return index >= 0 && index < accounts.count ? accounts.objectAt(index) || null : null
    }

    function neighborIndex(side) {
        if (side === 0)
            return currentIndex
        if (accountCount < 2 || (accountCount === 2 && side === -1))
            return -1
        return (currentIndex + side + accountCount) % accountCount
    }

    function select(direction) {
        if (loginPending || accountCount < 2)
            return

        const index = (currentIndex + direction + accountCount) % accountCount
        carousel.direction = accountCount === 2 ? 1 : direction
        slide.restart()

        selectedIndex = index
        password.clear()
        loginError = ""
        signingIn = false
        carousel.forceActiveFocus()
    }

    function openLogin() {
        signingIn = true
        password.forceActiveFocus()
        // Enter came from a keyboard. Keep the form and session picker visible.
        Qt.inputMethod.hide()
    }

    function closeLogin() {
        if (loginPending)
            return

        password.clear()
        loginError = ""
        signingIn = false
        if (accountCount)
            carousel.forceActiveFocus()
        else
            username.forceActiveFocus()
    }

    function submit() {
        const name = currentAccount ? currentAccount.loginName : username.text.trim()
        if (!name || sessions.currentIndex < 0 || loginPending)
            return

        loginError = ""
        loginPending = true
        sddm.login(name, password.text, sessions.currentIndex)
        password.clear()
    }

    function focusAccount() {
        if (signingIn || loginPending)
            return
        if (accountCount > 0)
            carousel.forceActiveFocus()
        else
            username.forceActiveFocus()
    }

    // SDDM can populate the model or activate the window after the theme loads.
    Component.onCompleted: Qt.callLater(root.focusAccount)
    onAccountCountChanged: Qt.callLater(root.focusAccount)
    Window.onActiveChanged: if (Window.active) Qt.callLater(root.focusAccount)

    // Enter must also work when the host Loader still owns keyboard focus.
    Shortcut {
        sequences: ["Return", "Enter"]
        context: Qt.WindowShortcut
        enabled: root.accountCount > 0 && !root.signingIn && !root.loginPending
        autoRepeat: false
        onActivated: root.openLogin()
    }

    Connections {
        target: sddm

        function onLoginFailed() {
            root.loginPending = false
            root.loginError = qsTr("Sign-in failed")
            password.forceActiveFocus()
        }
    }

    FontLoader {
        id: pixelFont
        source: "assets/Silkscreen-Regular.ttf"
    }

    Instantiator {
        id: accounts
        model: userModel

        delegate: QtObject {
            required property string name
            required property string realName
            readonly property string loginName: name
            readonly property string label: realName.trim() || name
        }
    }

    Item {
        id: artwork

        // Preserve the 2752 × 1536 skyline at a 1080-unit design height.
        width: 1935
        height: 1080
        anchors.centerIn: parent
        // On wide screens crop more sky than street to keep the form in view.
        anchors.verticalCenterOffset: Math.min(0, (root.height - height * scale) / 4)
        scale: Math.min(Math.max(root.width / width, root.height / height),
                        root.width / 1200, root.height / 880)

        Image {
            anchors.fill: parent
            source: "assets/virtuaverse-bg-no-subtitle.png"
            smooth: false
        }

        // Keep the street visible through the account names.
        Rectangle {
            y: 648
            width: parent.width
            height: parent.height - y
            gradient: Gradient {
                GradientStop { position: 0; color: "#00080618" }
                GradientStop { position: 0.28; color: "#80080618" }
                GradientStop { position: 0.52; color: login.visible ? "#b8080618" : "#60080618" }
                GradientStop { position: 1; color: "#30080618" }
            }
        }

        // Feather the artwork into the surrounding night on portrait and
        // ultrawide displays, where filling the screen would cut off the logo.
        Repeater {
            id: edges
            readonly property bool wide: root.width > artwork.width * artwork.scale + 1
            readonly property bool tall: root.height > artwork.height * artwork.scale + 1
            model: wide || tall ? 2 : 0

            delegate: Rectangle {
                required property int index
                width: edges.wide ? 160 : artwork.width
                height: edges.tall ? 120 : artwork.height
                x: index * (artwork.width - width)
                y: index * (artwork.height - height)
                rotation: index * 180
                gradient: Gradient {
                    orientation: edges.wide ? Gradient.Horizontal : Gradient.Vertical
                    GradientStop { position: 0; color: root.color }
                    GradientStop { position: 1; color: "transparent" }
                }
            }
        }

        FocusScope {
            id: carousel

            anchors.horizontalCenter: parent.horizontalCenter
            y: 734
            width: 780
            height: 64
            visible: root.accountCount > 0

            property int direction: 1
            property real remaining: 0
            clip: true

            NumberAnimation {
                id: slide
                target: carousel
                property: "remaining"
                from: 1
                to: 0
                duration: 260
                easing.type: Easing.OutCubic
            }

            Keys.onLeftPressed: root.select(-1)
            Keys.onRightPressed: root.select(1)

            Repeater {
                model: [-1, 0, 1]

                delegate: AccountLabel {
                    required property int modelData
                    readonly property int accountIndex: root.neighborIndex(modelData)
                    readonly property var account: root.accountAt(accountIndex)

                    side: modelData
                    font.family: pixelFont.name
                    width: selected ? 252 : 212
                    height: carousel.height
                    // Move the previous selection out while the next one slides in.
                    // With two accounts the neighbor always reappears on the right.
                    readonly property real travel: carousel.remaining * carousel.direction
                    readonly property bool entering: side === carousel.direction
                    x: Math.round((carousel.width - width) / 2 + (side + travel) * 280)
                    scale: selected ? 1 - 0.25 * carousel.remaining : 1
                    opacity: (entering ? 1 - carousel.remaining : 1)
                             * (root.signingIn && !selected ? 0.3 : 1)
                    visible: account !== null
                    enabled: !root.loginPending
                    text: account ? account.label : ""
                    onClicked: if (!selected) root.select(side)
                }
            }

            Repeater {
                model: [-1, 1]

                delegate: AbstractButton {
                    required property int modelData
                    width: 36
                    height: carousel.height
                    x: (carousel.width - width) / 2 + modelData * 147
                    visible: !root.signingIn && root.neighborIndex(modelData) >= 0
                    focusPolicy: Qt.NoFocus
                    hoverEnabled: true
                    Accessible.name: modelData < 0 ? qsTr("Previous account") : qsTr("Next account")
                    onClicked: root.select(modelData)

                    contentItem: Text {
                        text: parent.modelData < 0 ? "<" : ">"
                        font.family: pixelFont.name
                        font.pixelSize: 24
                        color: parent.hovered ? "#efdcff" : "#b588dd"
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    background: Item {}
                }
            }
        }

        FocusScope {
            id: login

            visible: root.signingIn || root.accountCount === 0
            anchors.horizontalCenter: carousel.horizontalCenter
            y: root.accountCount ? carousel.y + carousel.height + 6
                                 : carousel.y + (carousel.height - username.height) / 2
            width: 252
            height: form.height

            Keys.onEscapePressed: root.closeLogin()

            Column {
                id: form

                width: parent.width
                spacing: 8

                TextField {
                    id: username

                    visible: root.accountCount === 0
                    width: parent.width
                    height: 38
                    enabled: !root.loginPending
                    placeholderText: qsTr("Username")
                    Accessible.name: placeholderText
                    color: "#fff1ff"
                    placeholderTextColor: "#bfafd2"
                    font.pixelSize: 20
                    font.family: pixelFont.name
                    horizontalAlignment: TextInput.AlignHCenter
                    background: Rectangle { color: "#c0000000" }
                    onAccepted: if (text.trim()) root.openLogin()
                }

                PasswordPrompt {
                    id: password

                    visible: root.signingIn
                    width: parent.width
                    enabled: !root.loginPending
                    font.family: pixelFont.name
                    KeyNavigation.tab: sessions.visible ? sessions : null
                    onAccepted: root.submit()
                }

                ComboBox {
                    id: sessions
                    visible: root.signingIn && count > 1
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: form.width
                    height: 26
                    font.family: pixelFont.name
                    font.pixelSize: 16
                    model: sessionModel
                    textRole: "name"
                    currentIndex: count > 0 ? Math.max(0, sessionModel.lastIndex) : -1
                    enabled: count > 0 && !root.loginPending
                    Accessible.name: qsTr("Desktop session")
                    focusPolicy: Qt.StrongFocus

                    wheelEnabled: false

                    // A closed ComboBox activates items immediately on arrow keys
                    // and type-ahead. Only let it navigate inside the open list.
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            event.accepted = true
                        } else if (!sessions.popup.visible) {
                            event.accepted = event.key !== Qt.Key_Tab
                                && event.key !== Qt.Key_Backtab
                                && event.key !== Qt.Key_Escape
                        }
                    }
                    Keys.onReleased: event => {
                        if (event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter)
                            return
                        event.accepted = true
                        if (event.isAutoRepeat)
                            return
                        if (!sessions.popup.visible) {
                            sessions.popup.open()
                            return
                        }

                        const index = sessions.highlightedIndex
                        if (index < 0 || index >= sessions.count)
                            return
                        sessions.currentIndex = index
                        sessions.popup.close()
                        // Notify session handlers just as a mouse selection would.
                        password.forceActiveFocus()
                        sessions.activated(index)
                    }

                    palette.text: "#fff1ff"
                    palette.buttonText: "#fff1ff"
                    palette.base: "#160f24"
                    palette.window: "#160f24"
                    palette.highlight: "#41304f"
                    palette.highlightedText: "#fff1ff"
                    background: Item {}
                    indicator: Item {}
                    contentItem: Text {
                        text: "‹ " + sessions.displayText + " ›"
                        color: sessions.activeFocus || sessions.hovered ? "#57d9fc" : "#baa4cf"
                        font: sessions.font
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideRight
                    }
                }

                Text {
                    width: parent.width
                    visible: text !== ""
                    text: root.loginError
                    color: "#ffa8df"
                    font.family: pixelFont.name
                    font.pixelSize: 16
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }
            }
        }
    }
}
