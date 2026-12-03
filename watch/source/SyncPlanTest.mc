import Toybox.Lang;
import Toybox.Test;

function remoteEntry(version as String) as Dictionary {
    return ({ "updatedAt" => version }) as Dictionary;
}

(:test)
function syncDownloadsNewAndNewerSlots(logger as Test.Logger) as Boolean {
    var remote =
        [remoteEntry("2026-12-02"), remoteEntry("2026-12-03"), null, remoteEntry("D"), null] as Array<Dictionary?>;
    var local = ["2026-12-02", "2026-12-01", null, null, null] as Array<String?>;
    var slots = SyncPlan.slotsToDownload(remote, local);
    return slots.size() == 2 && slots[0] == 2 && slots[1] == 4;
}

(:test)
function syncKeepsWhatIsStoredWhenTheServerIsOlder(logger as Test.Logger) as Boolean {
    var remote = [remoteEntry("2026-12-01"), null, null, null, null] as Array<Dictionary?>;
    var local = ["2026-12-02", null, null, null, null] as Array<String?>;
    return SyncPlan.slotsToDownload(remote, local).size() == 0;
}

(:test)
function syncSkipsEverythingWhenVersionsMatch(logger as Test.Logger) as Boolean {
    var remote = [remoteEntry("A"), null, null, null, null] as Array<Dictionary?>;
    var local = ["A", null, null, null, null] as Array<String?>;
    return SyncPlan.slotsToDownload(remote, local).size() == 0 && SyncPlan.slotsToRemove(remote, local).size() == 0;
}

(:test)
function syncRemovesSlotsEmptiedOnTheServer(logger as Test.Logger) as Boolean {
    var remote = [null, remoteEntry("B"), null, null, null] as Array<Dictionary?>;
    var local = ["A", "B", null, null, "E"] as Array<String?>;
    var slots = SyncPlan.slotsToRemove(remote, local);
    return slots.size() == 2 && slots[0] == 1 && slots[1] == 5;
}

(:test)
function syncIgnoresServerEntryWithoutVersion(logger as Test.Logger) as Boolean {
    var remote = [({}) as Dictionary, null, null, null, null] as Array<Dictionary?>;
    var local = [null, null, null, null, null] as Array<String?>;
    return SyncPlan.slotsToDownload(remote, local).size() == 0;
}

(:test)
function newerComparesFixedWidthTimestamps(logger as Test.Logger) as Boolean {
    return (
        SyncPlan.isNewer("2026-12-02T03:43:14.346Z", null) &&
        SyncPlan.isNewer("2026-12-02T03:43:14.847Z", "2026-12-02T03:43:14.346Z") &&
        !SyncPlan.isNewer("2026-12-02T03:43:14.346Z", "2026-12-02T03:43:14.346Z") &&
        !SyncPlan.isNewer(null, "2026-12-02T03:43:14.346Z")
    );
}

(:test)
function compareOrdersByBytesThenByLength(logger as Test.Logger) as Boolean {
    return (
        SyncPlan.compare("2026-12-02", "2026-12-03") < 0 &&
        SyncPlan.compare("2026-12-03", "2026-12-02") > 0 &&
        SyncPlan.compare("2026-12-02", "2026-12-02") == 0 &&
        SyncPlan.compare("2026-12", "2026-12-02") < 0
    );
}
