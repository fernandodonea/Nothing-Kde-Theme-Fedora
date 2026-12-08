// The dock's app launcher in a plain window, fed by this system's real KMenu
// folders and KRunner search, without installing the panel. Run it through
// tests/launcher-preview.sh. Clicking an app really launches it; pinning,
// launch counts and settings stay in this window and are not saved.
import QtQuick
import QtQuick.Window
import org.kde.plasma.private.kicker as Kicker
import "../plasmoids/com.nothingplasma.panel/contents/ui/components" as Components
import "../plasmoids/com.nothingplasma.panel/contents/island/ui" as Island

Window {
    id: window
    // Set by launcher-preview.sh: "" to use the window, or a folder for PNGs.
    readonly property string shotDir: (Qt.application.arguments.find(arg => String(arg).startsWith("--shots=")) ?? "").slice(8)
    readonly property bool shooting: shotDir.length > 0
    readonly property bool light: Qt.application.arguments.indexOf("--light") >= 0
    readonly property bool flat: Qt.application.arguments.indexOf("--flat") >= 0
    width: 600; height: 470
    visible: true
    color: "transparent"
    title: "Nothing launcher preview"

    Component.onCompleted: {
        Island.Backend.preview = true;
        if (light) {
            Island.Cfg.backgroundColor = "#FFFFFF";
            Island.Cfg.cardColor = "#F2F2F2";
            Island.Cfg.textColor = "#000000";
            Island.Cfg.invertedColor = "#000000";
        }
    }

    // Same model setup as BottomPanel.qml.
    property var allAppsModel: null
    property var appCategories: []
    Kicker.RootModel {
        id: appsRoot
        flat: true
        sorted: true
        showSeparators: false
        showAllApps: true
        showRecentApps: false
        showRecentDocs: false
        showPowerSession: false
        autoPopulate: false
        onRefreshed: {
            const categories = [];
            for (let row = 1; row < appsRoot.count; ++row) {
                const model = appsRoot.modelForRow(row);
                if (!model || model.count === 0) continue;
                const index = appsRoot.index(row, 0);
                categories.push({name: String(appsRoot.data(index, Qt.DisplayRole) ?? ""),
                                 icon: appsRoot.data(index, Qt.DecorationRole), model: model});
            }
            window.allAppsModel = appsRoot.modelForRow(0);
            window.appCategories = categories;
            if (window.shooting) shots.start();
        }
        Component.onCompleted: appsRoot.refresh()
    }
    Kicker.RunnerModel {
        id: searchRunner
        mergeResults: true
        runners: ["krunner_services", "krunner_systemsettings", "calculator", "unitconverter",
            "locations", "krunner_placesrunner", "krunner_recentdocuments", "baloosearch"]
    }
    Kicker.ProcessRunner { id: menuEditor }

    // Stand-ins for the panel's configuration and dock.
    QtObject {
        id: config
        property bool launcherFolders: !window.flat
        property string launcherUsage: "{}"
    }
    QtObject {
        id: dock
        property var launcherList: []
        function launcherPosition(url) { return launcherList.indexOf(String(url)); }
    }

    Rectangle {
        anchors.fill: parent
        radius: 28
        color: Island.Theme.surface
        border.width: 1
        border.color: Island.Theme.outline
        Components.LauncherPage {
            id: page
            anchors.fill: parent
            active: true
            appsModel: window.allAppsModel
            categories: window.appCategories
            runnerModel: searchRunner
            panelConfig: config
            tasksModel: dock
            onPinRequested: url => {
                const list = dock.launcherList.slice();
                const at = list.indexOf(String(url));
                if (at >= 0) list.splice(at, 1); else list.push(String(url));
                dock.launcherList = list;
            }
            onEditFoldersRequested: menuEditor.runMenuEditor()
            onLaunched: console.info("launched; the real launcher would close here")
        }
    }

    // --shots=DIR: save the folder view, an open folder and a search, then quit.
    SequentialAnimation {
        id: shots
        function grab(name) {
            window.contentItem.grabToImage(result => {
                result.saveToFile(window.shotDir + "/launcher-" + name + ".png");
                console.info("saved " + window.shotDir + "/launcher-" + name + ".png");
            });
        }
        PauseAnimation { duration: 400 }
        ScriptAction { script: shots.grab(window.flat ? "flat" : "folders") }
        PauseAnimation { duration: 200 }
        ScriptAction { script: if (!window.flat) page.openFolder(page.folders.reduce((best, folder, i) => !folder.all && folder.count > page.folders[best].count ? i : best, Math.min(1, page.folders.length - 1))) }
        PauseAnimation { duration: 400 }
        ScriptAction { script: if (!window.flat) shots.grab("open-folder") }
        PauseAnimation { duration: 200 }
        ScriptAction { script: page.closeFolder() }
        PauseAnimation { duration: 300 }
        ScriptAction { script: shots.grab("after-back") }
        PauseAnimation { duration: 300 }
        ScriptAction { script: Qt.quit() }
    }
}
