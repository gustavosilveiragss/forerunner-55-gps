import Toybox.Lang;
import Toybox.Test;

(:test)
function startingMidRoutePointsAtTheNextManeuverAfterThere(logger as Test.Logger) as Boolean {
    var guidance = TrackTestRoutes.guidance(TrackTestRoutes.ELBOW);
    guidance.startAt(400.0f);
    guidance.onLocalFix(100.0f, 300.0f, 0.0f, 0.0f, 1000);

    return (
        guidance.state == GuidanceState.NAVIGATING &&
        guidance.kind == ManeuverKind.RIGHT &&
        TestMath.isNear(guidance.meters, 300, TestMath.METERS_TOLERANCE) &&
        TestMath.isNear(guidance.progress.along, 400, TestMath.METERS_TOLERANCE)
    );
}

(:test)
function doneMetersCountFromWhereTheRideStarted(logger as Test.Logger) as Boolean {
    var guidance = TrackTestRoutes.guidance(TrackTestRoutes.ELBOW);
    guidance.startAt(400.0f);
    guidance.onLocalFix(100.0f, 300.0f, 0.0f, 0.0f, 1000);
    var atTheStart = guidance.doneMeters();
    guidance.onLocalFix(180.0f, 300.0f, 0.0f, 0.0f, 1001);

    return atTheStart == 0 && TestMath.isNear(guidance.doneMeters(), 80, TestMath.METERS_TOLERANCE);
}

(:test)
function theTurnOnlyPassesTenMetersAfterThePoint(logger as Test.Logger) as Boolean {
    var guidance = TrackTestRoutes.walkElbow(TrackTestRoutes.guidance(TrackTestRoutes.ELBOW), 200);
    TrackTestRoutes.fix(guidance, 0, 295, 1000);
    var beforeTheTurn = guidance.kind == ManeuverKind.RIGHT && guidance.meters <= 5;

    guidance.onLocalFix(8.0f, 301.0f, 0.0f, 0.0f, 1001);
    var cuttingTheCorner = guidance.kind == ManeuverKind.RIGHT && guidance.meters == 0;

    guidance.onLocalFix(14.0f, 300.0f, 0.0f, 0.0f, 1002);
    var afterTheTurn = guidance.kind == ManeuverKind.RIGHT && guidance.meters > 300;

    return beforeTheTurn && cuttingTheCorner && afterTheTurn;
}

(:test)
function startsPointingAtTheFirstManeuver(logger as Test.Logger) as Boolean {
    var guidance = TrackTestRoutes.fix(TrackTestRoutes.guidance(TrackTestRoutes.ELBOW), 0, 0, 1001);

    return (
        guidance.state == GuidanceState.NAVIGATING &&
        guidance.kind == ManeuverKind.RIGHT &&
        TestMath.isNear(guidance.meters, 300, 2) &&
        guidance.alert == GuidanceAlert.NONE
    );
}

(:test)
function warnsOnceAtOneHundredMetersAndOnceAtThirty(logger as Test.Logger) as Boolean {
    var guidance = TrackTestRoutes.guidance(TrackTestRoutes.ELBOW);
    var alerts = [] as Array<Number>;
    var positions = [150, 195, 205, 210, 260, 271, 275] as Array<Number>;
    for (var index = 0; index < positions.size(); index++) {
        alerts.add(TrackTestRoutes.fix(guidance, 0, positions[index], 1001 + index).alert);
    }

    var expected = [0, 0, 1, 0, 0, 2, 0] as Array<Number>;
    return alerts.toString().equals(expected.toString());
}

(:test)
function crossingBothDistancesAtOnceWarnsOnlyTheNearOne(logger as Test.Logger) as Boolean {
    var guidance = TrackTestRoutes.fix(TrackTestRoutes.guidance(TrackTestRoutes.ELBOW), 0, 150, 1001);
    TrackTestRoutes.fix(guidance, 0, 285, 1002);
    var nearOnly = guidance.alert == GuidanceAlert.NEAR;
    TrackTestRoutes.fix(guidance, 0, 290, 1003);

    return nearOnly && guidance.alert == GuidanceAlert.NONE;
}

(:test)
function movesToTheSecondManeuverAfterTheFirstCorner(logger as Test.Logger) as Boolean {
    var guidance = TrackTestRoutes.fix(
        TrackTestRoutes.walkElbow(TrackTestRoutes.guidance(TrackTestRoutes.ELBOW), 300),
        50,
        300,
        1001
    );

    return (
        guidance.kind == ManeuverKind.RIGHT &&
        TestMath.isNear(guidance.meters, 350, 2) &&
        guidance.alert == GuidanceAlert.NONE
    );
}

(:test)
function afterTheLastManeuverTheTargetIsTheEnd(logger as Test.Logger) as Boolean {
    var guidance = TrackTestRoutes.fix(
        TrackTestRoutes.walkElbow(TrackTestRoutes.guidance(TrackTestRoutes.ELBOW), 700),
        400,
        250,
        1001
    );

    return (
        guidance.kind == ManeuverKind.ARRIVE &&
        TestMath.isNear(guidance.meters, 150, 2) &&
        guidance.alert == GuidanceAlert.NONE
    );
}

(:test)
function arrivesNearTheEndAfterMostOfTheRoute(logger as Test.Logger) as Boolean {
    var guidance = TrackTestRoutes.fix(
        TrackTestRoutes.walkElbow(TrackTestRoutes.guidance(TrackTestRoutes.ELBOW), 800),
        400,
        140,
        1001
    );
    var notYet = guidance.state == GuidanceState.NAVIGATING;
    TrackTestRoutes.fix(guidance, 400, 105, 1002);
    var arrived = guidance.state == GuidanceState.ARRIVED && guidance.kind == ManeuverKind.ARRIVE;
    TrackTestRoutes.fix(guidance, 400, 60, 1003);

    return notYet && arrived && guidance.state == GuidanceState.ARRIVED;
}

(:test)
function aLoopDoesNotArriveWhileStillAtTheStart(logger as Test.Logger) as Boolean {
    var guidance = TrackTestRoutes.fix(TrackTestRoutes.guidance(TrackTestRoutes.LOOP), 0, 3, 1001);

    return guidance.state == GuidanceState.NAVIGATING;
}

(:test)
function goesOffRouteWithTheDistanceToTheLine(logger as Test.Logger) as Boolean {
    var guidance = TrackTestRoutes.fix(TrackTestRoutes.guidance(TrackTestRoutes.ELBOW), -200, 150, 1001);

    return guidance.state == GuidanceState.OFF_ROUTE && TestMath.isNear(guidance.offMeters, 200, 2);
}

(:test)
function aLittleOffTheLineKeepsGuidingAndSaysHowFar(logger as Test.Logger) as Boolean {
    var guidance = TrackTestRoutes.guidance(TrackTestRoutes.ELBOW);
    TrackTestRoutes.fix(guidance, 0, 100, 1001);
    TrackTestRoutes.fix(guidance, -70, 180, 1002);
    var off = guidance.state == GuidanceState.NAVIGATING && TestMath.isNear(guidance.offMeters, 70, 2);
    var guiding = guidance.kind == ManeuverKind.RIGHT && TestMath.isNear(guidance.meters, 120, 3);
    TrackTestRoutes.fix(guidance, -5, 200, 1003);

    return (
        off && guiding && guidance.offMeters == 0 && TestMath.isNear(guidance.meters, 100, TestMath.METERS_TOLERANCE)
    );
}

(:test)
function losesAndRecoversTheGps(logger as Test.Logger) as Boolean {
    var guidance = TrackTestRoutes.fix(TrackTestRoutes.guidance(TrackTestRoutes.ELBOW), 0, 100, 1001);
    guidance.onTick(1001 + guidance.GPS_LOST_SECONDS);
    var stillFine = guidance.state == GuidanceState.NAVIGATING;
    guidance.onTick(1002 + guidance.GPS_LOST_SECONDS);
    var lost = guidance.state == GuidanceState.NO_GPS;
    TrackTestRoutes.fix(guidance, 0, 110, 1020);

    return stillFine && lost && guidance.state == GuidanceState.NAVIGATING;
}

(:test)
function convertsMicrodegreesToTheLocalGrid(logger as Test.Logger) as Boolean {
    var guidance = TrackTestRoutes.walkElbow(TrackTestRoutes.guidance(TrackTestRoutes.ELBOW), 100);
    var fix = new GpsFix();
    fix.latMicrodegrees = 10002000;
    fix.lonMicrodegrees = 20000000;
    guidance.onFix(fix, 1001);

    return (
        guidance.kind == ManeuverKind.RIGHT &&
        TestMath.isNear(guidance.meters, 77.6, 2) &&
        guidance.alert == GuidanceAlert.FAR
    );
}

(:test)
function aMutedGuidanceKeepsTheAlertForLater(logger as Test.Logger) as Boolean {
    var guidance = TrackTestRoutes.walkElbow(TrackTestRoutes.guidance(TrackTestRoutes.ELBOW), 100);
    guidance.isMuted = true;
    var muted = TrackTestRoutes.fix(guidance, 0, 210, 1001).alert == GuidanceAlert.NONE;

    guidance.isMuted = false;
    return muted && TrackTestRoutes.fix(guidance, 0, 215, 1002).alert == GuidanceAlert.FAR;
}

(:test)
function theStreetNameFollowsTheTargetManeuver(logger as Test.Logger) as Boolean {
    var track = TrackTestRoutes.track(TrackTestRoutes.ELBOW);
    track.streets = ["Rua Um", ""] as Array<String>;
    var guidance = TrackTestRoutes.fix(new Guidance(track, 1000), 0, 0, 1001);
    var first = guidance.streetName.equals("Rua Um");

    TrackTestRoutes.fix(TrackTestRoutes.walkElbow(guidance, 300), 50, 300, 1002);
    var second = guidance.streetName.equals("");

    TrackTestRoutes.fix(TrackTestRoutes.walkElbow(guidance, 700), 400, 250, 1003);
    return first && second && guidance.streetName.equals("");
}

(:test)
function aRouteWithoutStreetNamesHasNoStreetName(logger as Test.Logger) as Boolean {
    var guidance = TrackTestRoutes.fix(TrackTestRoutes.guidance(TrackTestRoutes.ELBOW), 0, 0, 1001);
    return guidance.streetName.equals("");
}
