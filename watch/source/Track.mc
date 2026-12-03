import Toybox.Lang;
import Toybox.Math;

// Rota decodificada. Os pontos ficam em metros numa grade local com origem no início da rota (x leste, y norte),
// e distances guarda os metros percorridos desde a largada até cada ponto.
class Track {
    const METERS_PER_MICRODEGREE = 0.11119508f;
    const RADIANS_PER_MICRODEGREE = 1.7453293e-8f;

    public var pointCount as Number;
    public var pointsX as Array<Float>;
    public var pointsY as Array<Float>;
    public var distances as Array<Float>;
    public var maneuverPoints as Array<Number> = [] as Array<Number>;
    public var maneuverKinds as Array<Number> = [] as Array<Number>;
    public var streets as Array<String> = [] as Array<String>;

    private var originLat as Number;
    private var originLon as Number;
    private var metersPerLonMicrodegree as Float;

    function initialize(count as Number, latMicrodegrees as Number, lonMicrodegrees as Number) {
        pointCount = count;
        originLat = latMicrodegrees;
        originLon = lonMicrodegrees;

        metersPerLonMicrodegree =
            METERS_PER_MICRODEGREE * (Math.cos(latMicrodegrees * RADIANS_PER_MICRODEGREE) as Float);

        pointsX = new Array<Float>[count];
        pointsY = new Array<Float>[count];
        distances = new Array<Float>[count];

        pointsX[0] = 0.0f;
        pointsY[0] = 0.0f;
        distances[0] = 0.0f;
    }

    function localX(lonMicrodegrees as Number) as Float {
        return (lonMicrodegrees - originLon) * metersPerLonMicrodegree;
    }

    function localY(latMicrodegrees as Number) as Float {
        return (latMicrodegrees - originLat) * METERS_PER_MICRODEGREE;
    }

    function totalMeters() as Float {
        return distances[pointCount - 1];
    }

    function maneuverMeters(index as Number) as Float {
        return distances[maneuverPoints[index]];
    }

    // Busca binária: o último trecho que começa antes da distância dada.
    function segmentAt(meters as Float) as Number {
        var low = 0;
        var high = pointCount - 2;

        while (low < high) {
            var middle = (low + high + 1) / 2;
            if (distances[middle] <= meters) {
                low = middle;
            } else {
                high = middle - 1;
            }
        }

        return low;
    }

    function xAt(meters as Float) as Float {
        return interpolate(pointsX, meters);
    }

    function yAt(meters as Float) as Float {
        return interpolate(pointsY, meters);
    }

    private function interpolate(values as Array<Float>, meters as Float) as Float {
        var index = segmentAt(meters);
        var length = distances[index + 1] - distances[index];
        var fraction = length > 0.0f ? (meters - distances[index]) / length : 0.0f;
        fraction = fraction < 0.0f ? 0.0f : fraction;
        fraction = fraction > 1.0f ? 1.0f : fraction;

        return values[index] + fraction * (values[index + 1] - values[index]);
    }
}
