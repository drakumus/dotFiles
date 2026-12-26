// SDDM login theme: the same Face.qml as the Quickshell lock screen
// (~/.config/quickshell/lock). Installed by ../install-sddm.sh into
// /usr/share/sddm/themes/dash (face/ is copied next to this file). No weather or sun times here: they are in the
// user's cache, and there is no session yet.
import QtQuick
import QtQuick.Window
import "face"

Rectangle {
    id: root
    width: 2560
    height: 1440
    color: "#1f2030"

    property int session: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property bool busy: false
    property string message: ""

    // the user to log in: last one, else the first in the list
    readonly property string user: userModel.lastUser !== "" ? userModel.lastUser
                                   : (userModel.count > 0 ? userModel.data(userModel.index(0, 0), Qt.UserRole + 1) : "")

    function sessionName(i) { return sessionModel.data(sessionModel.index(i, 0), Qt.UserRole + 4) ?? "" }

    Face {
        id: face
        anchors.fill: parent
        mode: "login"
        // KWin (the greeter compositor) may scale the screen: art stays at 2 physical px
        pixel: 1 / Screen.devicePixelRatio
        userName: root.user
        busy: root.busy
        message: root.message
        messageIsError: true
        capsOn: keyboard.capsLock
        onSubmit: pw => {
            root.message = ""
            root.busy = true
            sddm.login(root.user, pw, root.session)
        }

        ToolButton {
            u: face.u
            visible: sessionModel.rowCount() > 1
            text: "\uf2d0  " + root.sessionName(root.session)
            onClicked: root.session = (root.session + 1) % sessionModel.rowCount()
        }
        ToolButton { u: face.u; visible: sddm.canSuspend; text: "\uf186"; onClicked: sddm.suspend() }
        ToolButton { u: face.u; visible: sddm.canReboot; text: "\uf01e"; onClicked: sddm.reboot() }
        ToolButton { u: face.u; visible: sddm.canPowerOff; text: "\uf011"; onClicked: sddm.powerOff() }
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false
            root.message = "wrong password"
            face.fail()
            face.focusInput()
        }
    }
    Component.onCompleted: face.focusInput()
}
