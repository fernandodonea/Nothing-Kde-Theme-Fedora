pragma ComponentBehavior: Bound
import QtQuick
import QtQml.Models
import org.kde.kitemmodels as KItemModels

// The launcher's view of a Kicker model: it maps grid rows back to the source
// row to launch, and names the favoriteId role. Which apps appear, and in which
// folder, is up to KMenu (KDE Menu Editor can hide an app).
KItemModels.KSortFilterProxyModel {
    id: root
    property var inputModel: null
    readonly property ListModel emptyModel: ListModel {}
    // Integer role id behind "favoriteId" (resolved by the proxy's role name).
    readonly property int favoriteIdRole: root.filterRole
    function identity(value) { return String(value || "").replace(/^applications:/, ""); }
    function trigger(row, action, argument) {
        const source = root.mapToSource(root.index(row, 0));
        // QModelIndex.valid/row exist at runtime; qmllint has no type data for them.
        if (source.valid && root.inputModel) return root.inputModel.trigger(source.row, action, argument); // qmllint disable missing-property
        return false;
    }
    sourceModel: root.inputModel ?? root.emptyModel
    filterRoleName: "favoriteId"
}
