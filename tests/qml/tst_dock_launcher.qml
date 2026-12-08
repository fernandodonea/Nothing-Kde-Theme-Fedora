import QtQuick
import QtQuick.Window
import QtTest
import "../../plasmoids/com.nothingplasma.panel/contents/ui/components" as Components
import "../../plasmoids/com.nothingplasma.panel/contents/island/ui" as Island
Item {
    id: scene
    width: 620; height: 550
    ListModel {
        id: apps
        property int activatedRow: -1
        function trigger(row, action, arg) { activatedRow = row; }
    }
    ListModel {
        id: devApps
        property int activatedRow: -1
        function trigger(row, action, arg) { activatedRow = row; }
    }
    ListModel {
        id: systemApps
        property int activatedRow: -1
        function trigger(row, action, arg) { activatedRow = row; }
    }
    QtObject { id: config; property bool launcherFolders: true; property string launcherUsage: "{}" }
    QtObject {
        id: runner
        property string query: ""
        property int count: 0
        function modelForRow(row) { return null; }
    }
    QtObject {
        id: tasks
        property var launcherList: ["applications:test.desktop"]
        function launcherPosition(url) { return launcherList.indexOf(String(url)); }
    }
    Components.LauncherPage { id: page; anchors.fill: parent; appsModel: apps; runnerModel: runner; tasksModel: tasks }
    SignalSpy { id: launched; target: page; signalName: "launched" }
    SignalSpy { id: localSettings; target: page; signalName: "settingsRequested" }
    SignalSpy { id: systemSettings; target: page; signalName: "systemSettingsRequested" }
    TestCase {
        name: "DockLauncher"
        when: windowShown
        function init() {
            Island.Backend.preview = true;
            page.hiddenApps = [];
            page.categories = [];
            page.panelConfig = null;
            config.launcherFolders = true;
            page.active = false;
            page.resetSearch();
            apps.clear();
            apps.append({display:"Files", decoration:"system-file-manager", favoriteId:"test.desktop"});
            apps.append({display:"Terminal", decoration:"utilities-terminal", favoriteId:"terminal.desktop"});
            apps.append({display:"Settings", decoration:"preferences-system", favoriteId:"settings.desktop"});
            apps.activatedRow = -1;
            launched.clear();
            page.active = true;
            scene.Window.window.requestActivate();
            tryCompare(findChild(page, "dockAppGrid"), "count", 3);
            wait(30); // Let the scheduled initial search focus settle first.
        }
        function cleanup() { page.active = false; }
        function test_settings_left_and_right_are_separate() {
            localSettings.clear(); systemSettings.clear();
            const button = findChild(page, "launcherSettingsButton");
            mouseClick(button, button.width / 2, button.height / 2, Qt.RightButton);
            compare(systemSettings.count, 1); compare(localSettings.count, 0);
            mouseClick(button, button.width / 2, button.height / 2, Qt.LeftButton);
            compare(systemSettings.count, 1); compare(localSettings.count, 1);
        }
        function test_keyboard_grid_selection_launches_selected_app() {
            const search = findChild(page, "dockSearch");
            tryCompare(search, "activeFocus", true);
            keyClick(Qt.Key_Down);
            const grid = findChild(page, "dockAppGrid");
            tryCompare(grid, "focus", true);
            keyClick(Qt.Key_Right);
            compare(grid.currentIndex, 1);
            keyClick(Qt.Key_Return);
            compare(apps.activatedRow, 1);
            compare(launched.count, 1);
        }
        function test_search_uses_runner_and_does_not_launch_empty_result() {
            findChild(page, "dockSearch").text = "no-such-application";
            compare(runner.query, "no-such-application");
            tryCompare(findChild(page, "dockAppGrid"), "count", 0);
            page.activateFirst();
            compare(launched.count, 0);
        }
        function test_closing_clears_search() {
            findChild(page, "dockSearch").text = "Terminal";
            page.active = false;
            compare(runner.query, "");
            compare(findChild(page, "dockSearch").text, "");
        }
        function test_hidden_apps_are_removed_and_keyboard_maps_source_row() {
            page.hiddenApps = ["utilities-terminal.desktop", "test.desktop"];
            const grid = findChild(page, "dockAppGrid");
            tryCompare(grid, "count", 2);
            grid.currentIndex = 1;
            page.activateFirst();
            compare(apps.activatedRow, 2);
            page.hiddenApps = [];
            tryCompare(grid, "count", 3);
        }
        function useFolders() {
            devApps.clear();
            devApps.append({display:"Terminal", decoration:"utilities-terminal", favoriteId:"terminal.desktop"});
            devApps.append({display:"Editor", decoration:"accessories-text-editor", favoriteId:"editor.desktop"});
            devApps.activatedRow = -1;
            systemApps.clear();
            systemApps.append({display:"Settings", decoration:"preferences-system", favoriteId:"settings.desktop"});
            systemApps.activatedRow = -1;
            page.panelConfig = config;
            page.categories = [{name:"Development", icon:"applications-development", model: devApps},
                               {name:"System", icon:"applications-system", model: systemApps}];
            const folders = findChild(page, "launcherFolderGrid");
            tryCompare(folders, "count", 3); // All apps + two folders
            tryCompare(folders, "visible", true);
            compare(findChild(page, "dockAppGrid").visible, false);
            return folders;
        }
        function test_without_categories_the_flat_grid_stays() {
            compare(findChild(page, "launcherFolderGrid").visible, false);
            compare(findChild(page, "dockAppGrid").visible, true);
        }
        function test_folder_counts_and_previews_skip_hidden_apps() {
            useFolders();
            compare(page.folders[0].all, true);
            compare(page.folders[0].count, 3);
            compare(page.folders[1].name, "Development");
            compare(page.folders[1].count, 2);
            compare(page.folders[1].icons.length, 2);
            page.hiddenApps = ["editor.desktop", "settings.desktop"];
            compare(page.folders[1].count, 1);
            compare(page.folders.length, 2); // System is empty now and drops out
        }
        function test_keyboard_opens_folder_launches_and_returns() {
            const folders = useFolders();
            keyClick(Qt.Key_Down);
            tryCompare(folders, "activeFocus", true);
            keyClick(Qt.Key_Right);
            compare(folders.currentIndex, 1);
            keyClick(Qt.Key_Return);
            const grid = findChild(page, "dockAppGrid");
            tryCompare(grid, "visible", true);
            tryCompare(grid, "count", 2);
            compare(findChild(page, "launcherSectionTitle").text, "DEVELOPMENT");
            keyClick(Qt.Key_Right);
            keyClick(Qt.Key_Return);
            compare(devApps.activatedRow, 1);
            compare(apps.activatedRow, -1);
            compare(launched.count, 1);
            keyClick(Qt.Key_Escape);
            tryCompare(folders, "visible", true);
            compare(folders.currentIndex, 1);
            compare(folders.activeFocus, true);
        }
        function test_backspace_and_back_button_leave_folder() {
            const folders = useFolders();
            page.openFolder(2);
            tryCompare(findChild(page, "dockAppGrid"), "count", 1);
            keyClick(Qt.Key_Backspace);
            tryCompare(folders, "visible", true);
            page.openFolder(1);
            const back = findChild(page, "launcherFolderBack");
            tryCompare(back, "visible", true);
            mouseClick(back);
            tryCompare(folders, "visible", true);
        }
        function test_search_inside_folder_searches_everything_and_close_resets() {
            useFolders();
            page.openFolder(1);
            findChild(page, "dockSearch").text = "Files";
            compare(runner.query, "Files");
            compare(findChild(page, "launcherSectionTitle").text, "SEARCH RESULTS");
            page.active = false;
            compare(page.openFolderData, null);
            page.active = true;
            tryCompare(findChild(page, "launcherFolderGrid"), "visible", true);
        }
        function test_folders_can_be_turned_off() {
            useFolders();
            config.launcherFolders = false;
            tryCompare(findChild(page, "dockAppGrid"), "visible", true);
            compare(findChild(page, "launcherFolderGrid").visible, false);
            tryCompare(findChild(page, "dockAppGrid"), "count", 3);
        }
        function test_pin_identity_normalization() {
            compare(page.launcherUrlFor({favoriteId:"test.desktop"}), "applications:test.desktop");
            compare(page.isPinned({favoriteId:"test.desktop"}), true);
            compare(page.isPinned({favoriteId:"other.desktop"}), false);
            compare(page.launcherUrlFor({}), "");
        }
    }
}
