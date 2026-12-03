import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Test;

(:test)
module LargestRoute {
    const LARGEST_POINT_COUNT = 1800;
    const STEP_MICRODEGREES = 45;
    const MANEUVER_SPACING = 7;
    // Medido no simulador: 30,3 KB. O relógio tem cerca de 108 KB livres no menu.
    const MAX_DECODED_BYTES = 36000;

    // Rota no tamanho máximo do formato: uma volta em escadinha com uma manobra a cada 7 pontos.
    function routeBytes(maneuverCount as Number) as ByteArray {
        var bytes = []b;

        bytes.addAll(littleEndian(RouteFormat.VERSION, Lang.NUMBER_FORMAT_UINT8));
        bytes.addAll(littleEndian(LARGEST_POINT_COUNT, Lang.NUMBER_FORMAT_UINT16));
        bytes.addAll(littleEndian(-23550000, Lang.NUMBER_FORMAT_SINT32));
        bytes.addAll(littleEndian(-46630000, Lang.NUMBER_FORMAT_SINT32));

        for (var index = 1; index < LARGEST_POINT_COUNT; index++) {
            var eastwards = (index / MANEUVER_SPACING) % 2 == 0;
            bytes.addAll(littleEndian(eastwards ? STEP_MICRODEGREES : 0, Lang.NUMBER_FORMAT_SINT16));
            bytes.addAll(littleEndian(eastwards ? 0 : STEP_MICRODEGREES, Lang.NUMBER_FORMAT_SINT16));
        }

        bytes.addAll(littleEndian(maneuverCount, Lang.NUMBER_FORMAT_UINT16));

        for (var maneuver = 1; maneuver <= maneuverCount; maneuver++) {
            bytes.addAll(littleEndian(maneuver * MANEUVER_SPACING, Lang.NUMBER_FORMAT_UINT16));
            bytes.addAll(littleEndian(ManeuverKind.RIGHT, Lang.NUMBER_FORMAT_UINT8));
        }

        return bytes;
    }

    function littleEndian(value as Number, format as Lang.NumberFormat) as ByteArray {
        var bytes = new [format == Lang.NUMBER_FORMAT_UINT8 ? 1 : format == Lang.NUMBER_FORMAT_SINT32 ? 4 : 2]b;
        var options = { :offset => 0, :endianness => Lang.ENDIAN_LITTLE };
        bytes.encodeNumber(value, format, options);
        return bytes;
    }
}

(:test)
function theLargestRouteDecodesAndLeavesMemoryFree(logger as Test.Logger) as Boolean {
    var bytes = LargestRoute.routeBytes(RouteFormat.MAX_MANEUVERS);
    var freeBefore = System.getSystemStats().freeMemory;

    var reader = new ByteReader(bytes);
    var valid = RouteFormat.isValid(reader);
    var builder = new TrackBuilder(reader);
    var steps = 1;

    while (!builder.step(100)) {
        steps++;
    }

    var freeAfter = System.getSystemStats().freeMemory;
    logger.debug(
        "rota de " +
            bytes.size() +
            " B: " +
            steps +
            " passos, memória usada " +
            (freeBefore - freeAfter) +
            " B, livre " +
            freeAfter +
            " B"
    );
    var usedBytes = freeBefore - freeAfter;
    var fitsTheBudget = usedBytes < LargestRoute.MAX_DECODED_BYTES;
    return valid && builder.result().pointCount == LargestRoute.LARGEST_POINT_COUNT && fitsTheBudget;
}

(:test)
function aRouteWithTooManyManeuversIsRejected(logger as Test.Logger) as Boolean {
    var accepted = RouteFormat.isValid(new ByteReader(LargestRoute.routeBytes(RouteFormat.MAX_MANEUVERS)));
    var rejected = TrackTestRoutes.isRejected(LargestRoute.routeBytes(RouteFormat.MAX_MANEUVERS + 1));

    return accepted && rejected;
}

(:test)
function theProgressWalksTheLargestRoute(logger as Test.Logger) as Boolean {
    var builder = new TrackBuilder(new ByteReader(LargestRoute.routeBytes(RouteFormat.MAX_MANEUVERS)));
    builder.step(RouteFormat.MAX_BYTES);
    var track = builder.result();
    var guidance = new Guidance(track, 1000);

    for (var index = 0; index < track.pointCount; index += LargestRoute.MANEUVER_SPACING) {
        guidance.onLocalFix(track.pointsX[index], track.pointsY[index], 0.0f, 0.0f, 1001 + index);

        if (guidance.state == GuidanceState.OFF_ROUTE) {
            return false;
        }
    }

    return guidance.state == GuidanceState.ARRIVED;
}

(:test)
function aJumpOfKilometersOnAnEvenlySpacedRouteIsReacquired(logger as Test.Logger) as Boolean {
    var builder = new TrackBuilder(new ByteReader(LargestRoute.routeBytes(RouteFormat.MAX_MANEUVERS)));
    builder.step(RouteFormat.MAX_BYTES);
    var track = builder.result();
    var guidance = new Guidance(track, 1000);
    var spacing = LargestRoute.MANEUVER_SPACING;

    for (var index = 0; index <= 100; index += spacing) {
        guidance.onLocalFix(track.pointsX[index], track.pointsY[index], 0.0f, 0.0f, 1001 + index);
    }

    var target = 350 - (350 % spacing);
    var stepX = track.pointsX[target + 1] - track.pointsX[target];
    var stepY = track.pointsY[target + 1] - track.pointsY[target];
    var stepLength = Math.sqrt(stepX * stepX + stepY * stepY) as Float;
    guidance.onLocalFix(track.pointsX[target], track.pointsY[target], stepX / stepLength, stepY / stepLength, 1500);

    var remaining = track.totalMeters() - track.distances[target];
    return guidance.state == GuidanceState.NAVIGATING && TestMath.isNear(guidance.remainingMeters(), remaining, 5);
}
