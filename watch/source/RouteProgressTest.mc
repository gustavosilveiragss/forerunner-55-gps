import Toybox.Lang;
import Toybox.Test;

(:test)
function startingMidRouteTracksFromThereWithoutLookingAtTheStart(logger as Test.Logger) as Boolean {
    var progress = TrackTestRoutes.progress(TrackTestRoutes.ELBOW);
    progress.startAt(500.0f);
    progress.update(200.0f, 300.0f, 0.0f, 0.0f);
    var first = !progress.offRoute && TestMath.isNear(progress.along, 500, TestMath.METERS_TOLERANCE);
    progress.update(260.0f, 300.0f, 0.0f, 0.0f);

    return first && !progress.offRoute && TestMath.isNear(progress.along, 560, TestMath.METERS_TOLERANCE);
}

(:test)
function projectsAFixOnTheFirstLeg(logger as Test.Logger) as Boolean {
    var progress = TrackTestRoutes.progress(TrackTestRoutes.ELBOW);
    progress.update(3.0f, 150.0f, 0.0f, 0.0f);

    return (
        !progress.offRoute &&
        TestMath.isNear(progress.along, 150, TestMath.METERS_TOLERANCE) &&
        TestMath.isNear(progress.offMeters, 3, 0.5)
    );
}

(:test)
function followsTheRouteAroundACorner(logger as Test.Logger) as Boolean {
    var progress = TrackTestRoutes.progress(TrackTestRoutes.ELBOW);
    progress.update(0.0f, 150.0f, 0.0f, 0.0f);
    progress.update(0.0f, 300.0f, 0.0f, 0.0f);
    progress.update(100.0f, 302.0f, 0.0f, 0.0f);

    return !progress.offRoute && TestMath.isNear(progress.along, 400, TestMath.METERS_TOLERANCE);
}

(:test)
function beyondFortyMetersIsOffTheLineButStillTracked(logger as Test.Logger) as Boolean {
    var progress = TrackTestRoutes.progress(TrackTestRoutes.ELBOW);
    progress.update(0.0f, 150.0f, 0.0f, 0.0f);
    progress.update(60.0f, 150.0f, 0.0f, 0.0f);
    var drifting =
        progress.isOffLine && !progress.offRoute && TestMath.isNear(progress.offMeters, 60, TestMath.METERS_TOLERANCE);
    progress.update(60.0f, 190.0f, 0.0f, 0.0f);
    var advanced = TestMath.isNear(progress.along, 190, TestMath.METERS_TOLERANCE);
    progress.update(30.0f, 200.0f, 0.0f, 0.0f);

    return (
        drifting &&
        advanced &&
        !progress.isOffLine &&
        !progress.offRoute &&
        TestMath.isNear(progress.along, 200, TestMath.METERS_TOLERANCE)
    );
}

(:test)
function beyondOneHundredFiftyMetersIsLostAndKeepsTheProgress(logger as Test.Logger) as Boolean {
    var progress = TrackTestRoutes.progress(TrackTestRoutes.ELBOW);
    progress.update(0.0f, 150.0f, 0.0f, 0.0f);
    progress.update(-200.0f, 150.0f, 0.0f, 0.0f);
    var lost =
        progress.offRoute && progress.isOffLine && TestMath.isNear(progress.along, 150, TestMath.METERS_TOLERANCE);
    progress.update(30.0f, 160.0f, 0.0f, 0.0f);

    return lost && !progress.offRoute && TestMath.isNear(progress.along, 160, TestMath.METERS_TOLERANCE);
}

(:test)
function offTheLineTheProgressNeverRecedes(logger as Test.Logger) as Boolean {
    var progress = TrackTestRoutes.walkNorth(TrackTestRoutes.progress(TrackTestRoutes.ELBOW), 200);
    progress.update(70.0f, 150.0f, 0.0f, 0.0f);

    return progress.isOffLine && !progress.offRoute && TestMath.isNear(progress.along, 200, TestMath.METERS_TOLERANCE);
}

(:test)
function reacquiresTheRouteFarAheadAfterAShortcut(logger as Test.Logger) as Boolean {
    var progress = TrackTestRoutes.progress(TrackTestRoutes.ELBOW);
    progress.update(0.0f, 150.0f, 0.0f, 0.0f);
    progress.update(400.0f, 200.0f, 0.0f, -1.0f);

    return !progress.offRoute && TestMath.isNear(progress.along, 800, TestMath.METERS_TOLERANCE);
}

(:test)
function aLoopDoesNotJumpToItsEndWhenBackAtTheStart(logger as Test.Logger) as Boolean {
    var progress = TrackTestRoutes.progress(TrackTestRoutes.LOOP);
    progress.update(0.0f, 0.0f, 0.0f, 0.0f);
    progress.update(0.0f, 3.0f, 0.0f, 0.0f);

    return !progress.offRoute && TestMath.isNear(progress.along, 3, TestMath.METERS_TOLERANCE);
}

(:test)
function aLoopStillFinishesAtItsEnd(logger as Test.Logger) as Boolean {
    var progress = TrackTestRoutes.progress(TrackTestRoutes.LOOP);
    var path =
        [
            [0, 100],
            [0, 200],
            [100, 200],
            [100, 100],
            [100, 0],
            [50, 0],
            [0, 3],
        ] as Array<Array<Number> >;
    for (var index = 0; index < path.size(); index++) {
        progress.update(path[index][0].toFloat(), path[index][1].toFloat(), 0.0f, 0.0f);
    }

    return !progress.offRoute && TestMath.isNear(progress.along, 600, TestMath.METERS_TOLERANCE);
}

(:test)
function anOutAndBackRouteStartsOnTheOutboundLeg(logger as Test.Logger) as Boolean {
    var progress = TrackTestRoutes.walkNorth(TrackTestRoutes.progress(TrackTestRoutes.OUT_AND_BACK), 300);
    var outbound = TestMath.isNear(progress.along, 300, TestMath.METERS_TOLERANCE);
    progress.update(0.0f, 500.0f, 0.0f, 0.0f);
    progress.update(1.0f, 480.0f, 0.0f, -1.0f);
    var turned = TestMath.isNear(progress.along, 520, TestMath.METERS_TOLERANCE);
    progress.update(1.0f, 400.0f, 0.0f, -1.0f);

    return outbound && turned && TestMath.isNear(progress.along, 600, TestMath.METERS_TOLERANCE);
}

(:test)
function theProgressNeverRecedesMoreThanTenMeters(logger as Test.Logger) as Boolean {
    var progress = TrackTestRoutes.walkNorth(TrackTestRoutes.progress(TrackTestRoutes.OUT_AND_BACK), 200);
    progress.update(0.0f, 194.0f, 0.0f, 0.0f);
    var jitterFollowed = TestMath.isNear(progress.along, 194, TestMath.METERS_TOLERANCE);
    progress.update(0.0f, 170.0f, 0.0f, 0.0f);

    return jitterFollowed && !progress.offRoute && TestMath.isNear(progress.along, 184, TestMath.METERS_TOLERANCE);
}

(:test)
function aParkedRiderIsNotStolenByTheReturnLeg(logger as Test.Logger) as Boolean {
    var progress = TrackTestRoutes.walkNorth(TrackTestRoutes.progress(TrackTestRoutes.NARROW_RETURN), 400);
    var eastwards = [1.0f, 5.0f, 3.0f, 6.0f] as Array<Float>;

    for (var fix = 0; fix < 40; fix++) {
        progress.update(eastwards[fix % 4], 440.0f + (fix % 3) * 2, 0.0f, 0.0f);

        if (progress.offRoute || progress.along < 400.0f || progress.along > 450.0f) {
            return false;
        }
    }

    return true;
}

(:test)
function theHeadingKeepsTheRiderOnTheOutboundLeg(logger as Test.Logger) as Boolean {
    var blind = TrackTestRoutes.walkNorth(TrackTestRoutes.progress(TrackTestRoutes.WIDE_RETURN), 400);
    var guided = TrackTestRoutes.walkNorth(TrackTestRoutes.progress(TrackTestRoutes.WIDE_RETURN), 400);
    blind.update(9.0f, 490.0f, 0.0f, 0.0f);
    guided.update(9.0f, 490.0f, 0.0f, 1.0f);

    var blindJumped = blind.along > 515.0f;
    return blindJumped && TestMath.isNear(guided.along, 490, 8) && !guided.offRoute;
}

(:test)
function aGpsSpikeAheadDoesNotLoseTheRoute(logger as Test.Logger) as Boolean {
    var progress = TrackTestRoutes.progress(TrackTestRoutes.ELBOW);
    progress.update(0.0f, 100.0f, 0.0f, 0.0f);
    progress.update(0.0f, 130.0f, 0.0f, 0.0f);
    progress.update(0.0f, 100.0f, 0.0f, 0.0f);

    var recovered = !progress.offRoute && progress.along >= 120.0f && progress.along <= 130.0f;
    progress.update(0.0f, 108.0f, 0.0f, 0.0f);

    return recovered && !progress.offRoute;
}

(:test)
function aFirstFixFarFromTheStartDoesNotJumpIntoTheRoute(logger as Test.Logger) as Boolean {
    var progress = TrackTestRoutes.progress(TrackTestRoutes.ELBOW);
    progress.update(400.0f, 200.0f, 0.0f, 0.0f);

    return progress.offRoute && progress.along == 0.0f;
}

(:test)
function aDetourOnAParallelStreetDoesNotJumpToTheReturnLeg(logger as Test.Logger) as Boolean {
    var progress = TrackTestRoutes.walkNorth(TrackTestRoutes.progress(TrackTestRoutes.WIDE_RETURN), 300);
    progress.update(45.0f, 330.0f, 0.0f, 1.0f);
    progress.update(45.0f, 380.0f, 0.0f, 1.0f);

    return progress.isOffLine && !progress.offRoute && TestMath.isNear(progress.along, 380, TestMath.METERS_TOLERANCE);
}

(:test)
function aRiderWhoJoinsTheRouteLateStillFindsIt(logger as Test.Logger) as Boolean {
    var progress = TrackTestRoutes.progress(TrackTestRoutes.ELBOW);
    var path =
        [
            [60, 0],
            [60, 100],
            [60, 200],
            [20, 200],
            [0, 200],
        ] as Array<Array<Number> >;

    for (var index = 0; index < path.size(); index++) {
        progress.update(path[index][0].toFloat(), path[index][1].toFloat(), 0.0f, 0.0f);
    }

    return !progress.offRoute && TestMath.isNear(progress.along, 200, TestMath.METERS_TOLERANCE);
}

(:test)
function aGpsGapAroundTheTurnKeepsTheReturnLeg(logger as Test.Logger) as Boolean {
    var progress = TrackTestRoutes.walkNorth(TrackTestRoutes.progress(TrackTestRoutes.WIDE_RETURN), 400);
    progress.update(0.0f, 460.0f, 0.0f, 1.0f);
    progress.update(12.0f, 430.0f, 0.0f, -1.0f);

    return !progress.offRoute && TestMath.isNear(progress.along, 582, 8);
}

(:test)
function aSpikeAheadIsUndoneAfterAFewFixes(logger as Test.Logger) as Boolean {
    var progress = TrackTestRoutes.walkNorth(TrackTestRoutes.progress(TrackTestRoutes.OUT_AND_BACK), 200);
    progress.update(0.0f, 320.0f, 0.0f, 1.0f);
    var jumped = TestMath.isNear(progress.along, 320, TestMath.METERS_TOLERANCE);
    var offDuring = 0;

    for (var meters = 208; meters <= 232; meters += 8) {
        progress.update(0.0f, meters.toFloat(), 0.0f, 1.0f);
        offDuring += progress.isOffLine ? 1 : 0;
    }

    return jumped && offDuring == 3 && !progress.isOffLine && TestMath.isNear(progress.along, 232, 3);
}

(:test)
function crossingBetweenLegsOffTheRouteDoesNotJump(logger as Test.Logger) as Boolean {
    var progress = TrackTestRoutes.walkNorth(TrackTestRoutes.progress(TrackTestRoutes.WIDE_RETURN), 300);
    progress.update(60.0f, 330.0f, 1.0f, 0.0f);

    return progress.isOffLine && !progress.offRoute && TestMath.isNear(progress.along, 330, TestMath.METERS_TOLERANCE);
}

(:test)
function theDistanceToTheNearestScannedSegmentIsShownWhenNothingIsReachable(logger as Test.Logger) as Boolean {
    var progress = TrackTestRoutes.walkNorth(TrackTestRoutes.progress(TrackTestRoutes.OUT_AND_BACK), 400);
    progress.update(0.0f, 300.0f, 0.0f, 0.0f);

    return (
        progress.isOffLine &&
        !progress.offRoute &&
        progress.offMeters < 60.0f &&
        TestMath.isNear(progress.along, 400, TestMath.METERS_TOLERANCE)
    );
}
