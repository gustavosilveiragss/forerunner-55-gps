import Toybox.Lang;
import Toybox.Test;

(:test)
function decodesTheElbowRouteLikeTheSiteEncodedIt(logger as Test.Logger) as Boolean {
    var track = TrackTestRoutes.track(TrackTestRoutes.ELBOW);

    return (
        track.pointCount == 19 &&
        TestMath.isNear(track.totalMeters(), 900, 3) &&
        TestMath.isNear(track.pointsY[6], 300, TestMath.METERS_TOLERANCE) &&
        TestMath.isNear(track.pointsX[6], 0, TestMath.METERS_TOLERANCE) &&
        TestMath.isNear(track.pointsX[14], 400, TestMath.METERS_TOLERANCE) &&
        TestMath.isNear(track.pointsY[18], 100, TestMath.METERS_TOLERANCE)
    );
}

(:test)
function decodesManeuverPointsAndKinds(logger as Test.Logger) as Boolean {
    var elbow = TrackTestRoutes.track(TrackTestRoutes.ELBOW);
    var all = TrackTestRoutes.track(TrackTestRoutes.ALL_KINDS);

    var elbowOk =
        elbow.maneuverPoints.size() == 2 &&
        elbow.maneuverPoints[0] == 6 &&
        elbow.maneuverPoints[1] == 14 &&
        elbow.maneuverKinds[0] == ManeuverKind.RIGHT;

    var allOk = all.maneuverPoints.size() == 7;
    for (var index = 0; allOk && index < 7; index++) {
        allOk = all.maneuverPoints[index] == index + 1 && all.maneuverKinds[index] == index + 1;
    }

    return elbowOk && allOk;
}

(:test)
function decodingInSmallStepsGivesTheSameTrack(logger as Test.Logger) as Boolean {
    var builder = new TrackBuilder(new ByteReader(TrackTestRoutes.elbowBytes()));
    var steps = 0;
    while (!builder.step(4)) {
        steps++;
    }

    var whole = TrackTestRoutes.track(TrackTestRoutes.ELBOW);
    var track = builder.result();
    return steps == 4 && track.totalMeters() == whole.totalMeters() && track.maneuverPoints.size() == 2;
}

(:test)
function aFinishedBuilderKeepsAnswering(logger as Test.Logger) as Boolean {
    var builder = new TrackBuilder(new ByteReader(TrackTestRoutes.bytes(TrackTestRoutes.ELBOW)));
    builder.step(1000);
    return builder.step(1000) && builder.result().maneuverPoints.size() == 2;
}

(:test)
function acceptsEverySiteRoute(logger as Test.Logger) as Boolean {
    var encodedRoutes =
        [TrackTestRoutes.ELBOW, TrackTestRoutes.ALL_KINDS, TrackTestRoutes.LOOP, TrackTestRoutes.OUT_AND_BACK] as
        Array<String>;
    for (var index = 0; index < encodedRoutes.size(); index++) {
        if (!RouteFormat.isValid(new ByteReader(TrackTestRoutes.bytes(encodedRoutes[index])))) {
            return false;
        }
    }

    return true;
}

(:test)
function rejectsRoutesTheDecoderCannotTrust(logger as Test.Logger) as Boolean {
    var wrongVersion = TrackTestRoutes.elbowBytes();
    wrongVersion[0] = 2;
    var truncated = TrackTestRoutes.elbowBytes().slice(0, TrackTestRoutes.elbowBytes().size() - 1);
    var trailing = TrackTestRoutes.elbowBytes();
    trailing.add(0);
    var tooShort = TrackTestRoutes.elbowBytes().slice(0, RouteFormat.HEADER_BYTES - 1);

    return (
        TrackTestRoutes.isRejected(wrongVersion) &&
        TrackTestRoutes.isRejected(truncated) &&
        TrackTestRoutes.isRejected(trailing) &&
        TrackTestRoutes.isRejected(tooShort)
    );
}

(:test)
function rejectsManeuversOutOfOrderOutsideTheRouteOrWithAnUnknownKind(logger as Test.Logger) as Boolean {
    var first = RouteFormat.maneuversOffset(19) + RouteFormat.COUNT_BYTES;
    var second = first + RouteFormat.MANEUVER_BYTES;

    var disordered = TrackTestRoutes.elbowBytes();
    disordered[second] = 3;
    var onTheLastPoint = TrackTestRoutes.elbowBytes();
    onTheLastPoint[second] = 18;
    var unknownKind = TrackTestRoutes.elbowBytes();
    unknownKind[first + RouteFormat.KIND_OFFSET] = ManeuverKind.ARRIVE;
    var atTheStart = TrackTestRoutes.elbowBytes();
    atTheStart[first] = 0;

    return (
        TrackTestRoutes.isRejected(disordered) &&
        TrackTestRoutes.isRejected(onTheLastPoint) &&
        TrackTestRoutes.isRejected(unknownKind) &&
        TrackTestRoutes.isRejected(atTheStart)
    );
}
