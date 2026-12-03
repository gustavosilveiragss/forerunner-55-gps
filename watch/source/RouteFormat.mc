import Toybox.Lang;

// Layout do formato binário v1 de site/src/routeFormat.ts, em little-endian.
module RouteFormat {
    const VERSION = 1;
    const MAX_BYTES = 8192;
    const HEADER_BYTES = 11;
    const POINT_BYTES = 4;
    const DELTA_BYTES = 2;
    const MAX_MANEUVERS = 255;
    const COUNT_BYTES = 2;
    const MANEUVER_BYTES = 3;
    const MIN_POINTS = 2;
    const VERSION_OFFSET = 0;
    const POINT_COUNT_OFFSET = 1;
    const ORIGIN_LAT_OFFSET = 3;
    const ORIGIN_LON_OFFSET = 7;
    const KIND_OFFSET = 2;

    function maneuversOffset(pointCount as Number) as Number {
        return HEADER_BYTES + (pointCount - 1) * POINT_BYTES;
    }

    // Confere o que o decodificador assume: versão, tamanho exato e manobras em ordem dentro da rota.
    function isValid(reader as ByteReader) as Boolean {
        var size = reader.size();
        if (size < HEADER_BYTES || size > MAX_BYTES || reader.uint8(VERSION_OFFSET) != VERSION) {
            return false;
        }

        var pointCount = reader.uint16(POINT_COUNT_OFFSET);
        var countOffset = maneuversOffset(pointCount);
        if (pointCount < MIN_POINTS || size < countOffset + COUNT_BYTES) {
            return false;
        }

        var maneuverCount = reader.uint16(countOffset);
        var firstManeuver = countOffset + COUNT_BYTES;
        if (maneuverCount > MAX_MANEUVERS || size != firstManeuver + maneuverCount * MANEUVER_BYTES) {
            return false;
        }

        return areManeuversValid(reader, firstManeuver, maneuverCount, pointCount);
    }

    function areManeuversValid(
        reader as ByteReader,
        firstOffset as Number,
        maneuverCount as Number,
        pointCount as Number
    ) as Boolean {
        var previous = 0;

        for (var index = 0; index < maneuverCount; index++) {
            var offset = firstOffset + index * MANEUVER_BYTES;
            var pointIndex = reader.uint16(offset);
            var kind = reader.uint8(offset + KIND_OFFSET);

            var insideRoute = pointIndex > previous && pointIndex <= pointCount - 2;
            if (!insideRoute || kind < ManeuverKind.SLIGHT_LEFT || kind > ManeuverKind.U_TURN) {
                return false;
            }

            previous = pointIndex;
        }

        return true;
    }
}
