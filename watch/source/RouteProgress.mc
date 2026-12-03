import Toybox.Lang;
import Toybox.Math;

// A busca que decidiu a posição: perto do progresso, longa à frente ou longa também para trás.
module SearchMode {
    const NEAR = 0;
    const FAR = 1;
    const RECOVER = 2;
}

// Projeta a posição do GPS na linha da rota e guarda o progresso, em metros desde a largada.
// O progresso só avança o quanto o ciclista andou desde a posição anterior, mais uma folga: parado, a perna da volta
// de uma rua de ida e volta, a poucos metros da ida, fica fora do alcance. Recua no máximo 10 m por posição e ignora
// trechos mais de 50 m atrás. Com o rumo do GPS (acima de 1,5 m/s), trechos no sentido oposto são ignorados.
// Fora da rota, e só com rumo, a busca longa olha até 3 km à frente por trechos alinhados com o rumo. Depois de
// três posições fora da rota ela olha também para trás, porque o progresso pode ter saltado por uma posição ruim.
// Até 150 m da linha (offRoute falso) o progresso segue o ciclista mesmo fora dos 40 m dela (isOffLine), para a
// navegação continuar e a rota ser retomada do ponto certo quando ele voltar. Fora dos 40 m ele só avança ou fica:
// recuar só vale na linha, senão um salto do GPS à frente nunca seria desfeito. Além dos 150 m ele está perdido
// (offRoute).
// A busca longa só roda depois de a rota ter sido encontrada uma vez. Antes disso a janela cresce com o que o
// ciclista andou, para quem larga a 41 a 100 m do início e entra na rota mais adiante.
class RouteProgress {
    const OFF_ROUTE_METERS = 40.0f;
    const LOST_METERS = 150.0f;
    const START_SEARCH_METERS = 150.0f;
    const MOVEMENT_SLACK_METERS = 50.0f;
    const REACQUIRE_METERS = 3000.0f;
    const REACQUIRE_EVERY_FIXES = 3;
    const RECOVER_AFTER_FIXES = 3;
    const RECOVER_SEGMENTS_BEHIND = 300;
    const MAX_SEGMENTS_PER_UPDATE = 600;
    const BACKTRACK_METERS = 10.0f;
    const DISCARD_BEHIND_METERS = 50.0f;
    const COSINE_SQUARED_LIMIT = 0.25f;
    const FARTHEST_SQUARED = 1.0e30f;
    const NEAR = SearchMode.NEAR;
    const FAR = SearchMode.FAR;
    const RECOVER = SearchMode.RECOVER;

    public var along as Float = 0.0f;
    public var offMeters as Float = 0.0f;
    public var offRoute as Boolean = false;
    public var isOffLine as Boolean = false;
    public var searchMode as Number = SearchMode.NEAR;
    public var scannedSegments as Number = 0;

    private var track as Track;
    private var segment as Number = 0;
    private var hasJoined as Boolean = false;
    private var offRouteFixes as Number = 0;
    private var hasLast as Boolean = false;
    private var lastX as Float = 0.0f;
    private var lastY as Float = 0.0f;
    private var traveledBeforeJoining as Float = 0.0f;
    private var directionX as Float = 0.0f;
    private var directionY as Float = 0.0f;
    private var hasHeading as Boolean = false;
    private var segmentsLeft as Number = 0;
    private var scanMode as Number = NEAR;
    private var scanLimit as Float = 0.0f;
    private var bestSegment as Number = 0;
    private var bestAlong as Float = 0.0f;
    private var bestSquared as Float = FARTHEST_SQUARED;
    private var nearestSquared as Float = FARTHEST_SQUARED;

    function initialize(route as Track) {
        track = route;
    }

    // O rumo é o do GPS como vetor unitário (leste, norte), ou zeros quando não há rumo confiável.
    function update(x as Float, y as Float, headingEast as Float, headingNorth as Float) as Void {
        directionX = headingEast;
        directionY = headingNorth;
        hasHeading = headingEast != 0.0f || headingNorth != 0.0f;
        segmentsLeft = MAX_SEGMENTS_PER_UPDATE;
        bestSquared = FARTHEST_SQUARED;
        nearestSquared = FARTHEST_SQUARED;

        searchMode = NEAR;
        search(NEAR, x, y, nearbyMeters(x, y));

        if (isFarFromRoute() && canSearchFar()) {
            searchMode = offRouteFixes >= RECOVER_AFTER_FIXES ? RECOVER : FAR;
            search(searchMode, x, y, REACQUIRE_METERS);
        }

        scannedSegments = MAX_SEGMENTS_PER_UPDATE - segmentsLeft;

        lastX = x;
        lastY = y;
        hasLast = true;
        finish();
    }

    private function finish() as Void {
        isOffLine = isFarFromRoute();
        offRoute = bestSquared > LOST_METERS * LOST_METERS;
        var shownSquared = offRoute && nearestSquared < FARTHEST_SQUARED ? nearestSquared : bestSquared;
        var hasDistance = shownSquared < FARTHEST_SQUARED;
        offMeters = hasDistance ? Math.sqrt(shownSquared) as Float : OFF_ROUTE_METERS;

        offRouteFixes = isOffLine ? offRouteFixes + 1 : 0;

        if (offRoute || (isOffLine && bestAlong < along)) {
            return;
        }

        hasJoined = true;
        segment = bestSegment;
        along = bestAlong;
    }

    // Largada do meio da rota: o progresso começa onde o localizador achou o ciclista, já com a rota encontrada.
    function startAt(startAlong as Float) as Void {
        along = startAlong;
        segment = track.segmentAt(startAlong);
        hasJoined = true;
    }

    // Quanto o progresso pode avançar numa posição: o que o ciclista andou desde a anterior, mais uma folga.
    private function nearbyMeters(x as Float, y as Float) as Float {
        var movedX = hasLast ? x - lastX : 0.0f;
        var movedY = hasLast ? y - lastY : 0.0f;
        var moved = Math.sqrt(movedX * movedX + movedY * movedY) as Float;

        if (hasJoined) {
            return moved + MOVEMENT_SLACK_METERS;
        }

        traveledBeforeJoining += moved;
        var window = START_SEARCH_METERS + traveledBeforeJoining;
        return window < REACQUIRE_METERS ? window : REACQUIRE_METERS;
    }

    private function canSearchFar() as Boolean {
        return hasJoined && hasHeading && offRouteFixes % REACQUIRE_EVERY_FIXES == 0;
    }

    private function isFarFromRoute() as Boolean {
        return bestSquared > OFF_ROUTE_METERS * OFF_ROUTE_METERS;
    }

    private function search(mode as Number, x as Float, y as Float, windowMeters as Float) as Void {
        scanMode = mode;
        scanLimit = along + windowMeters;
        var lastIndex = track.pointCount - 2;

        for (var index = firstIndex(); index <= lastIndex && segmentsLeft > 0; index++) {
            if (mode != RECOVER && track.distances[index] > scanLimit) {
                return;
            }

            segmentsLeft--;
            consider(index, x, y);
        }
    }

    private function firstIndex() as Number {
        if (scanMode == RECOVER) {
            return segment > RECOVER_SEGMENTS_BEHIND ? segment - RECOVER_SEGMENTS_BEHIND : 0;
        }

        var index = segment;
        while (index > 0 && track.distances[index] > along - DISCARD_BEHIND_METERS) {
            index--;
        }

        return index;
    }

    private function consider(index as Number, x as Float, y as Float) as Void {
        var startX = track.pointsX[index];
        var startY = track.pointsY[index];
        var spanX = track.pointsX[index + 1] - startX;
        var spanY = track.pointsY[index + 1] - startY;
        var lengthSquared = spanX * spanX + spanY * spanY;

        if (!isInsideHeading(spanX, spanY, lengthSquared)) {
            return;
        }

        var fraction = lengthSquared > 0.0f ? ((x - startX) * spanX + (y - startY) * spanY) / lengthSquared : 0.0f;
        fraction = fraction < 0.0f ? 0.0f : fraction;
        fraction = fraction > 1.0f ? 1.0f : fraction;

        var candidateAlong = track.distances[index] + fraction * (track.distances[index + 1] - track.distances[index]);
        var offX = x - (startX + spanX * fraction);
        var offY = y - (startY + spanY * fraction);
        var squared = offX * offX + offY * offY;
        nearestSquared = squared < nearestSquared ? squared : nearestSquared;

        if (squared < bestSquared && isReachable(candidateAlong)) {
            bestSquared = squared;
            bestSegment = index;
            bestAlong = scanMode == RECOVER ? candidateAlong : clampBacktrack(candidateAlong);
        }
    }

    private function isReachable(candidateAlong as Float) as Boolean {
        return scanMode == RECOVER || (candidateAlong <= scanLimit && candidateAlong >= along - DISCARD_BEHIND_METERS);
    }

    private function clampBacktrack(candidateAlong as Float) as Float {
        var floor = along - BACKTRACK_METERS;
        return candidateAlong > floor ? candidateAlong : floor;
    }

    // Perto do progresso só o sentido oposto ao rumo (mais de 120 graus) é ignorado. Na busca longa o trecho precisa
    // estar a menos de 60 graus do rumo, porque um trecho de lado ou de volta seria outra perna da rota.
    private function isInsideHeading(spanX as Float, spanY as Float, lengthSquared as Float) as Boolean {
        if (!hasHeading) {
            return true;
        }

        var dot = spanX * directionX + spanY * directionY;
        var isDecisive = dot * dot > COSINE_SQUARED_LIMIT * lengthSquared;
        if (scanMode == NEAR) {
            return !(dot < 0.0f && isDecisive);
        }

        return dot > 0.0f && isDecisive;
    }
}
