import Toybox.Lang;
import Toybox.Math;

// Decodifica a rota aos poucos: cada chamada a step consome alguns pontos, para não passar do tempo de uma callback.
// Só aceita bytes que passaram em RouteFormat.isValid.
class TrackBuilder {
    private var reader as ByteReader;
    private var track as Track;
    private var nextPoint as Number = 1;
    private var lat as Number;
    private var lon as Number;
    private var isDone as Boolean = false;

    function initialize(source as ByteReader) {
        reader = source;
        lat = reader.int32(RouteFormat.ORIGIN_LAT_OFFSET);
        lon = reader.int32(RouteFormat.ORIGIN_LON_OFFSET);
        track = new Track(reader.uint16(RouteFormat.POINT_COUNT_OFFSET), lat, lon);
    }

    function result() as Track {
        return track;
    }

    // Devolve true quando a rota inteira, com as manobras, está pronta.
    function step(maxPoints as Number) as Boolean {
        var limit = nextPoint + maxPoints;
        if (limit > track.pointCount) {
            limit = track.pointCount;
        }

        while (nextPoint < limit) {
            readPoint(nextPoint);
            nextPoint++;
        }

        if (nextPoint == track.pointCount && !isDone) {
            readManeuvers();
            isDone = true;
        }

        return isDone;
    }

    private function readPoint(index as Number) as Void {
        var offset = RouteFormat.HEADER_BYTES + (index - 1) * RouteFormat.POINT_BYTES;
        lat += reader.int16(offset);
        lon += reader.int16(offset + RouteFormat.DELTA_BYTES);

        var x = track.localX(lon);
        var y = track.localY(lat);
        var spanX = x - track.pointsX[index - 1];
        var spanY = y - track.pointsY[index - 1];
        track.pointsX[index] = x;
        track.pointsY[index] = y;
        track.distances[index] = track.distances[index - 1] + (Math.sqrt(spanX * spanX + spanY * spanY) as Float);
    }

    private function readManeuvers() as Void {
        var countOffset = RouteFormat.maneuversOffset(track.pointCount);
        var count = reader.uint16(countOffset);
        var first = countOffset + RouteFormat.COUNT_BYTES;

        for (var index = 0; index < count; index++) {
            var offset = first + index * RouteFormat.MANEUVER_BYTES;
            track.maneuverPoints.add(reader.uint16(offset));
            track.maneuverKinds.add(reader.uint8(offset + RouteFormat.KIND_OFFSET));
        }
    }
}
