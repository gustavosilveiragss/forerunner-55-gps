import Toybox.Lang;
import Toybox.Test;

(:test)
function loadsAValidSiteRoute(logger as Test.Logger) as Boolean {
    var builder = RouteLoader.fromEncoded(TrackTestRoutes.ELBOW);

    return builder != null && builder.step(1000) && builder.result().pointCount == 19;
}

(:test)
function refusesTextThatIsNotARoute(logger as Test.Logger) as Boolean {
    return (
        RouteLoader.fromEncoded("") == null &&
        RouteLoader.fromEncoded("AAAA") == null &&
        RouteLoader.fromEncoded("isto não é base64 !!!") == null
    );
}

(:test)
function readsTheRouteOfASlot(logger as Test.Logger) as Boolean {
    RouteStore.remove(4);
    var emptyIsNull = RouteLoader.begin(4) == null;
    RouteStore.save(4, "Teste", "v1", TrackTestRoutes.ELBOW, null);
    var loaded = RouteLoader.begin(4) != null;
    RouteStore.remove(4);

    return emptyIsNull && loaded;
}
