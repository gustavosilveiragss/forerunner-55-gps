import Toybox.Lang;
import Toybox.Position;
import Toybox.Test;

(:test)
function onlyUsableOrGoodAccuracyCounts(logger as Test.Logger) as Boolean {
    return (
        !StartGate.isUsable(null) &&
        !StartGate.isUsable(Position.QUALITY_NOT_AVAILABLE) &&
        !StartGate.isUsable(Position.QUALITY_LAST_KNOWN) &&
        !StartGate.isUsable(Position.QUALITY_POOR) &&
        StartGate.isUsable(Position.QUALITY_USABLE) &&
        StartGate.isUsable(Position.QUALITY_GOOD)
    );
}

(:test)
function measuresTheDistanceToTheFirstPoint(logger as Test.Logger) as Boolean {
    var route = TrackTestRoutes.track(TrackTestRoutes.ELBOW);

    return (
        StartGate.metersToStart(route, 10000000, 20000000) == 0 &&
        TestMath.isNear(StartGate.metersToStart(route, 10000900, 20000000), 100, 1) &&
        TestMath.isNear(StartGate.metersToStart(route, 10000000, 19997000), 328, 3)
    );
}

(:test)
function opensWithinOneHundredMetersOfTheStartAndAUsableFix(logger as Test.Logger) as Boolean {
    return (
        StartGate.status(true, 100, null) == StartGate.READY &&
        StartGate.status(true, 0, null) == StartGate.READY &&
        StartGate.status(true, 0, 5000) == StartGate.READY &&
        StartGate.status(false, 0, 0) == StartGate.SEARCHING &&
        StartGate.status(false, 5000, 0) == StartGate.SEARCHING
    );
}

(:test)
function opensWithinOneHundredMetersOfTheRouteAnywhere(logger as Test.Logger) as Boolean {
    return (
        StartGate.status(true, 3000, 100) == StartGate.READY &&
        StartGate.status(true, 3000, 0) == StartGate.READY &&
        StartGate.status(true, 3000, 101) == StartGate.FAR &&
        StartGate.status(true, 101, 5000) == StartGate.FAR
    );
}

(:test)
function startsFromAnyDistanceOnceThereIsAFixAndALocation(logger as Test.Logger) as Boolean {
    return (
        StartGate.canStart(StartGate.READY) &&
        StartGate.canStart(StartGate.FAR) &&
        !StartGate.canStart(StartGate.LOCATING) &&
        !StartGate.canStart(StartGate.SEARCHING) &&
        StartGate.canStart(StartGate.status(true, 5000, 20000))
    );
}

(:test)
function waitsForTheLocatorBeforeSayingFar(logger as Test.Logger) as Boolean {
    return StartGate.status(true, 101, null) == StartGate.LOCATING;
}

(:test)
function startsFromTheBeginningNearTheStartAndFromTheLocatedPointElsewhere(logger as Test.Logger) as Boolean {
    return (
        StartGate.startAlong(0, 4000.0f) == 0.0f &&
        StartGate.startAlong(100, 4000.0f) == 0.0f &&
        StartGate.startAlong(101, 4000.0f) == 4000.0f
    );
}

(:test)
function searchHintTellsWaitWeakOrNoSignal(logger as Test.Logger) as Boolean {
    return (
        StartGate.searchHint(0, false) == StartGate.HINT_WAIT &&
        StartGate.searchHint(59, false) == StartGate.HINT_WAIT &&
        StartGate.searchHint(60, false) == StartGate.HINT_NONE &&
        StartGate.searchHint(5, true) == StartGate.HINT_WEAK &&
        StartGate.searchHint(90, true) == StartGate.HINT_WEAK
    );
}
