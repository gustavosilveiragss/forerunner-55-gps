import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;

function sameText(actual as String?, expected as String) as Boolean {
    return actual != null && actual.equals(expected);
}

(:test)
function storeSavesAndReadsARoute(logger as Test.Logger) as Boolean {
    RouteStore.remove(3);
    var saved = RouteStore.save(3, "Casa", "2026-12-02T10:00:00Z", "AQID", null);
    var readBack =
        sameText(RouteStore.name(3), "Casa") &&
        sameText(RouteStore.updatedAt(3), "2026-12-02T10:00:00Z") &&
        sameText(RouteStore.encoded(3), "AQID");
    RouteStore.remove(3);
    return saved && readBack;
}

(:test)
function theLastSlotSavesAndReadsLikeTheOthers(logger as Test.Logger) as Boolean {
    var last = RouteStore.SLOT_COUNT;
    RouteStore.remove(last);
    var saved = RouteStore.save(last, "Ultima", "v1", "AQID", null);
    var readBack = sameText(RouteStore.name(last), "Ultima") && sameText(RouteStore.encoded(last), "AQID");
    RouteStore.remove(last);

    return saved && readBack && RouteStore.name(last) == null;
}

(:test)
function storeReplacesTheRouteOfASlot(logger as Test.Logger) as Boolean {
    RouteStore.remove(3);
    RouteStore.save(3, "Antiga", "v1", "AAAA", null);
    RouteStore.save(3, "Nova", "v2", "BBBB", null);
    var replaced = sameText(RouteStore.name(3), "Nova") && sameText(RouteStore.encoded(3), "BBBB");
    RouteStore.remove(3);
    return replaced;
}

(:test)
function storeForgetsARemovedRoute(logger as Test.Logger) as Boolean {
    RouteStore.remove(4);
    RouteStore.save(4, "Praça", "v1", "AQID", null);
    var presentBefore = sameText(RouteStore.name(4), "Praça") && sameText(RouteStore.encoded(4), "AQID");
    RouteStore.remove(4);
    var goneAfter = RouteStore.name(4) == null && RouteStore.updatedAt(4) == null && RouteStore.encoded(4) == null;
    return presentBefore && goneAfter;
}

(:test)
function storeListsVersionsBySlot(logger as Test.Logger) as Boolean {
    RouteStore.remove(1);
    RouteStore.remove(2);
    RouteStore.save(2, "Casa", "v2", "AQID", null);
    var versions = RouteStore.updatedAtBySlot();
    var listed = versions.size() == RouteStore.SLOT_COUNT && versions[0] == null && sameText(versions[1], "v2");
    RouteStore.remove(2);
    return listed;
}

(:test)
function storeDropsOnlyRoutesWithoutMeta(logger as Test.Logger) as Boolean {
    RouteStore.remove(2);
    RouteStore.remove(5);
    RouteStore.save(5, "Fica", "v1", "AQID", null);
    Application.Storage.setValue("route2", "orfa");
    RouteStore.dropOrphans();
    var result = RouteStore.encoded(2) == null && sameText(RouteStore.encoded(5), "AQID");
    RouteStore.remove(5);
    return result;
}

(:test)
function storeKeepsTheStreetNamesOfARoute(logger as Test.Logger) as Boolean {
    RouteStore.remove(3);
    RouteStore.save(3, "Casa", "v1", "AQID", ["Rua A", "", "Rua C"] as Array<String>);
    var names = RouteStore.streets(3);
    var kept = names.size() == 3 && names[0].equals("Rua A") && names[1].equals("") && names[2].equals("Rua C");
    RouteStore.save(3, "Casa", "v2", "AQID", null);
    var dropped = RouteStore.streets(3).size() == 0;
    RouteStore.remove(3);
    return kept && dropped;
}

(:test)
function removingARouteAlsoRemovesItsStreetNames(logger as Test.Logger) as Boolean {
    RouteStore.remove(2);
    RouteStore.save(2, "Casa", "v1", "AQID", ["Rua A"] as Array<String>);
    RouteStore.remove(2);
    return RouteStore.streets(2).size() == 0;
}

(:test)
function orphanStreetNamesAreDropped(logger as Test.Logger) as Boolean {
    RouteStore.remove(4);
    Application.Storage.setValue("streets4", ["Rua orfa"] as Array<Application.Storage.ValueType>);
    RouteStore.dropOrphans();
    return RouteStore.streets(4).size() == 0;
}

(:test)
function storeAcceptsTheLargestListOfStreetNames(logger as Test.Logger) as Boolean {
    var names = [] as Array<String>;
    for (var index = 0; index < 255; index++) {
        names.add("Av. Presidente Affonso C");
    }

    RouteStore.remove(1);
    var saved = RouteStore.save(1, "Longa", "v1", "AQID", names);
    var readBack = RouteStore.streets(1);
    var kept = readBack.size() == 255 && readBack[254].equals("Av. Presidente Affonso C");
    RouteStore.remove(1);
    return saved && kept;
}
