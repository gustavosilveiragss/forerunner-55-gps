import Toybox.Lang;
import Toybox.Test;

(:test)
function headingIsKeptWhileTheWatchIsTooSlowToHaveOne(logger as Test.Logger) as Boolean {
    var keeper = new HeadingKeeper();
    var fix = new GpsFix();
    keeper.update(fix);
    var emptyAtFirst = !keeper.hasHeading && keeper.north == 1.0f;

    fix.headingEast = 1.0f;
    keeper.update(fix);
    fix.headingEast = 0.0f;
    keeper.update(fix);

    return emptyAtFirst && keeper.hasHeading && keeper.east == 1.0f && keeper.north == 0.0f;
}

(:test)
function headingNorthKeepsTheMapNorthUpAndEastOnTheRight(logger as Test.Logger) as Boolean {
    var projection = new MapProjection();
    projection.set(100.0f, 200.0f, 0.0f, 1.0f, 2.0f);

    return (
        TestMath.isNear(projection.screenX(100.0f, 200.0f), MapLayout.CENTER_X, 0.01) &&
        TestMath.isNear(projection.screenY(100.0f, 200.0f), MapLayout.CENTER_Y, 0.01) &&
        TestMath.isNear(projection.screenX(110.0f, 200.0f), MapLayout.CENTER_X + 20, 0.01) &&
        TestMath.isNear(projection.screenY(100.0f, 230.0f), MapLayout.CENTER_Y - 60, 0.01)
    );
}

(:test)
function headingEastPutsNorthOnTheLeftAndEastAhead(logger as Test.Logger) as Boolean {
    var projection = new MapProjection();
    projection.set(0.0f, 0.0f, 1.0f, 0.0f, 1.0f);

    return (
        TestMath.isNear(projection.screenX(0.0f, 50.0f), MapLayout.CENTER_X - 50, 0.01) &&
        TestMath.isNear(projection.screenY(0.0f, 50.0f), MapLayout.CENTER_Y, 0.01) &&
        TestMath.isNear(projection.screenX(50.0f, 0.0f), MapLayout.CENTER_X, 0.01) &&
        TestMath.isNear(projection.screenY(50.0f, 0.0f), MapLayout.CENTER_Y - 50, 0.01)
    );
}

(:test)
function headingSouthTurnsTheMapUpsideDown(logger as Test.Logger) as Boolean {
    var projection = new MapProjection();
    projection.set(0.0f, 0.0f, 0.0f, -1.0f, 1.0f);

    return (
        TestMath.isNear(projection.screenY(0.0f, -40.0f), MapLayout.CENTER_Y - 40, 0.01) &&
        TestMath.isNear(projection.screenX(40.0f, 0.0f), MapLayout.CENTER_X - 40, 0.01)
    );
}

(:test)
function theScaleStartsAtTheSmallestBarAndGrowsWithTheDistanceToTheRoute(logger as Test.Logger) as Boolean {
    return (
        MapScale.choose(0, 0) == 0 &&
        MapScale.choose(0, 320) == 0 &&
        MapScale.choose(0, 321) == 1 &&
        MapScale.choose(0, 5000) == 4 &&
        MapScale.choose(0, 1000000) == MapScale.BAR_METERS.size() - 1
    );
}

(:test)
function theScaleOnlyShrinksWithRoomToSpare(logger as Test.Logger) as Boolean {
    return (
        MapScale.choose(1, 300) == 1 &&
        MapScale.choose(1, 250) == 0 &&
        MapScale.choose(2, 700) == 2 &&
        MapScale.choose(2, 625) == 1
    );
}

(:test)
function theBarAlwaysSpansTheSamePixels(logger as Test.Logger) as Boolean {
    return (
        TestMath.isNear(MapScale.pixelsPerMeter(0) * 200.0f, MapScale.BAR_PIXELS, 0.01) &&
        TestMath.isNear(MapScale.pixelsPerMeter(3) * 2000.0f, MapScale.BAR_PIXELS, 0.01)
    );
}

(:test)
function aSegmentInsideTheScreenIsKeptWhole(logger as Test.Logger) as Boolean {
    var clip = new LineClip();
    var visible = clip.clip(10.0f, 10.0f, 150.0f, 90.0f);

    return visible && clip.startX == 10.0f && clip.endY == 90.0f && clip.endsInside;
}

(:test)
function aSegmentLeavingTheScreenIsCutAtTheEdge(logger as Test.Logger) as Boolean {
    var clip = new LineClip();
    var visible = clip.clip(100.0f, 100.0f, 100.0f, 5000.0f);

    return visible && TestMath.isNear(clip.endY, MapLayout.CLIP_MAX, 0.01) && !clip.endsInside && clip.endX == 100.0f;
}

(:test)
function aSegmentCrossingTheScreenFromOutsideToOutsideIsCutOnBothSides(logger as Test.Logger) as Boolean {
    var clip = new LineClip();
    var visible = clip.clip(-5000.0f, 100.0f, 5000.0f, 100.0f);

    return (
        visible &&
        TestMath.isNear(clip.startX, MapLayout.CLIP_MIN, 0.01) &&
        TestMath.isNear(clip.endX, MapLayout.CLIP_MAX, 0.01)
    );
}

(:test)
function aSegmentAwayFromTheScreenIsDropped(logger as Test.Logger) as Boolean {
    var clip = new LineClip();

    return !clip.clip(300.0f, 0.0f, 900.0f, 200.0f) && !clip.clip(-500.0f, -500.0f, -400.0f, 1000.0f);
}

(:test)
function theRoutePointAtADistanceIsInterpolated(logger as Test.Logger) as Boolean {
    var route = TrackTestRoutes.track(TrackTestRoutes.ELBOW);

    return (
        TestMath.isNear(route.xAt(0.0f), 0.0f, 0.01) &&
        TestMath.isNear(route.yAt(100.0f), 100.0f, 0.5) &&
        TestMath.isNear(route.xAt(route.totalMeters()), route.pointsX[route.pointCount - 1], 0.01) &&
        TestMath.isNear(route.yAt(route.totalMeters() + 500.0f), route.pointsY[route.pointCount - 1], 0.01)
    );
}
