import Toybox.Lang;
import Toybox.Math;

// Acha em que ponto da rota o ciclista está, em qualquer trecho, para largar ou retomar do meio dela.
// A varredura é feita em passos, para uma rota grande não estourar o tempo de uma chamada: cada passo olha até
// STEP_SEGMENTS trechos e, ao fim da rota, publica o melhor e recomeça com a posição mais nova. Se o ciclista andar
// bem mais que isso no meio de uma varredura, ela recomeça. Sem rumo, vale o trecho mais próximo e, num empate, o
// primeiro.
class RouteLocator {
    const STEP_SEGMENTS = 600;
    const RESTART_METERS = 50.0f;
    const FARTHEST_SQUARED = 1.0e30f;

    public var hasResult as Boolean = false;
    public var along as Float = 0.0f;
    public var distanceMeters as Float = 0.0f;

    private var track as Track;
    private var cursor as Number = 0;
    private var passX as Float = 0.0f;
    private var passY as Float = 0.0f;
    private var bestSquared as Float = FARTHEST_SQUARED;
    private var bestAlong as Float = 0.0f;

    function initialize(route as Track) {
        track = route;
    }

    function step(x as Float, y as Float) as Void {
        if (cursor > 0 && movedSincePassStarted(x, y) > RESTART_METERS) {
            cursor = 0;
            hasResult = false;
        }

        if (cursor == 0) {
            passX = x;
            passY = y;
            bestSquared = FARTHEST_SQUARED;
        }

        var lastIndex = track.pointCount - 2;
        var stopIndex = cursor + STEP_SEGMENTS - 1;
        stopIndex = stopIndex < lastIndex ? stopIndex : lastIndex;

        for (var index = cursor; index <= stopIndex; index++) {
            consider(index, x, y);
        }

        if (stopIndex >= lastIndex) {
            publish();
            return;
        }

        cursor = stopIndex + 1;
    }

    // Ao reabrir o mapa o resultado antigo não vale mais: o ciclista andou desde então.
    function forget() as Void {
        cursor = 0;
        hasResult = false;
    }

    private function movedSincePassStarted(x as Float, y as Float) as Float {
        var movedX = x - passX;
        var movedY = y - passY;
        return Math.sqrt(movedX * movedX + movedY * movedY) as Float;
    }

    private function publish() as Void {
        cursor = 0;
        hasResult = true;
        along = bestAlong;
        distanceMeters = Math.sqrt(bestSquared) as Float;
    }

    private function consider(index as Number, x as Float, y as Float) as Void {
        var startX = track.pointsX[index];
        var startY = track.pointsY[index];
        var spanX = track.pointsX[index + 1] - startX;
        var spanY = track.pointsY[index + 1] - startY;
        var lengthSquared = spanX * spanX + spanY * spanY;

        var fraction = lengthSquared > 0.0f ? ((x - startX) * spanX + (y - startY) * spanY) / lengthSquared : 0.0f;
        fraction = fraction < 0.0f ? 0.0f : fraction;
        fraction = fraction > 1.0f ? 1.0f : fraction;

        var offX = x - (startX + spanX * fraction);
        var offY = y - (startY + spanY * fraction);
        var squared = offX * offX + offY * offY;

        if (squared < bestSquared) {
            bestSquared = squared;
            bestAlong = track.distances[index] + fraction * (track.distances[index + 1] - track.distances[index]);
        }
    }
}
