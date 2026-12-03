import Toybox.Lang;
import Toybox.Test;

function routeFields(name as Object?, version as Object?, encoded as Object?) as Dictionary {
    return ({ "name" => name, "updatedAt" => version, "d" => encoded }) as Dictionary;
}

(:test)
function listWithOneEntryPerSlotIsAccepted(logger as Test.Logger) as Boolean {
    var routes = new Array<Dictionary?>[RouteStore.SLOT_COUNT];
    routes[0] = { "updatedAt" => "v1" };
    routes[3] = { "updatedAt" => "v4" };
    var remote = SyncPayload.remoteRoutes(({ "routes" => routes }) as Dictionary);
    return remote != null && remote.size() == RouteStore.SLOT_COUNT && remote[1] == null && remote[3] != null;
}

(:test)
function listWithWrongShapeIsRejected(logger as Test.Logger) as Boolean {
    var tooShort = ({ "routes" => [null, null] as Array }) as Dictionary;
    var wrongEntries = new Array<String?>[RouteStore.SLOT_COUNT];
    wrongEntries[1] = "texto";
    var notDictionaryEntry = ({ "routes" => wrongEntries }) as Dictionary;
    var noRoutes = ({}) as Dictionary;
    return (
        SyncPayload.remoteRoutes(tooShort) == null &&
        SyncPayload.remoteRoutes(notDictionaryEntry) == null &&
        SyncPayload.remoteRoutes(noRoutes) == null &&
        SyncPayload.remoteRoutes("texto") == null &&
        SyncPayload.remoteRoutes(null) == null
    );
}

(:test)
function routeWithThreeFilledTextsIsValid(logger as Test.Logger) as Boolean {
    return SyncPayload.isValidRoute(routeFields("Casa", "v1", "AQID"));
}

(:test)
function routeWithMissingOrWrongFieldIsInvalid(logger as Test.Logger) as Boolean {
    return (
        !SyncPayload.isValidRoute(routeFields("", "v1", "AQID")) &&
        !SyncPayload.isValidRoute(routeFields("Casa", null, "AQID")) &&
        !SyncPayload.isValidRoute(routeFields("Casa", "v1", 42)) &&
        !SyncPayload.isValidRoute(({}) as Dictionary) &&
        !SyncPayload.isValidRoute("texto") &&
        !SyncPayload.isValidRoute(null)
    );
}

(:test)
function streetNamesMustBeAListOfTexts(logger as Test.Logger) as Boolean {
    var valid = SyncPayload.streets(({ "streets" => ["Rua A", ""] as Array }) as Dictionary);
    var missing = SyncPayload.streets(({}) as Dictionary);
    var notAList = SyncPayload.streets(({ "streets" => "Rua A" }) as Dictionary);
    var mixed = SyncPayload.streets(({ "streets" => ["Rua A", 5] as Array }) as Dictionary);

    return valid != null && valid.size() == 2 && missing == null && notAList == null && mixed == null;
}
