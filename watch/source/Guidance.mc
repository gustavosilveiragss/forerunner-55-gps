import Toybox.Lang;
import Toybox.Math;

module GuidanceState {
    const NAVIGATING = 0;
    const OFF_ROUTE = 1;
    const ARRIVED = 2;
    const NO_GPS = 3;
}

module GuidanceAlert {
    const NONE = 0;
    const FAR = 1;
    const NEAR = 2;
}

// Decide o que mostrar a cada posição: a próxima manobra e a distância até ela, fora da rota, chegada e perda
// do GPS. Os avisos de vibração saem uma vez por manobra e distância. Tudo fica em campos, sem alocar por posição.
class Guidance {
    const ARRIVAL_METERS = 30.0f;
    const ARRIVAL_PROGRESS = 0.9f;
    const GPS_LOST_SECONDS = 10;
    const MAX_OFF_METERS = 99999;
    const PASSED_HYSTERESIS_METERS = 15.0f;
    // Quem corta a curva por dentro tem a posição projetada no trecho seguinte antes de chegar ao ponto da curva, por
    // quanto vale o desvio lateral do GPS. A manobra só passa quando o progresso a ultrapassa por essa folga.
    const PASSED_MARGIN_METERS = 10.0f;

    public var state as Number = GuidanceState.NAVIGATING;
    public var kind as Number = ManeuverKind.ARRIVE;
    public var streetName as String = "";
    public var meters as Number = 0;
    public var offMeters as Number = 0;
    public var alert as Number = GuidanceAlert.NONE;
    public var isMuted as Boolean = false;
    public var farAlertMeters as Number = 100;
    public var nearAlertMeters as Number = 30;
    public var progress as RouteProgress;
    public var localX as Float = 0.0f;
    public var localY as Float = 0.0f;

    public var track as Track;
    public var nextManeuver as Number = 0;
    private var farAlerted as Number = -1;
    private var nearAlerted as Number = -1;
    private var startMeters as Float = 0.0f;
    private var lastFixSeconds as Number;

    function initialize(route as Track, nowSeconds as Number) {
        track = route;
        progress = new RouteProgress(route);
        lastFixSeconds = nowSeconds;
        chooseTarget();
    }

    // Largada do meio da rota: a próxima manobra é a primeira depois de onde o ciclista está.
    function startAt(startAlong as Float) as Void {
        startMeters = startAlong;
        progress.startAt(startAlong);
        chooseTarget();
    }

    function onFix(fix as GpsFix, nowSeconds as Number) as Void {
        var x = track.localX(fix.lonMicrodegrees);
        var y = track.localY(fix.latMicrodegrees);
        onLocalFix(x, y, fix.headingEast, fix.headingNorth, nowSeconds);
    }

    function onLocalFix(
        x as Float,
        y as Float,
        headingEast as Float,
        headingNorth as Float,
        nowSeconds as Number
    ) as Void {
        lastFixSeconds = nowSeconds;
        localX = x;
        localY = y;
        alert = GuidanceAlert.NONE;
        offMeters = 0;
        progress.update(x, y, headingEast, headingNorth);

        if (isArrived(x, y)) {
            state = GuidanceState.ARRIVED;
            kind = ManeuverKind.ARRIVE;
            meters = 0;
            return;
        }

        if (progress.offRoute) {
            state = GuidanceState.OFF_ROUTE;
            offMeters = progress.offMeters < MAX_OFF_METERS ? progress.offMeters.toNumber() : MAX_OFF_METERS;
            return;
        }

        state = GuidanceState.NAVIGATING;
        offMeters = progress.isOffLine ? progress.offMeters.toNumber() : 0;
        chooseTarget();
        raiseAlert();
    }

    // Sem posição nova por tempo demais, o que está na tela deixou de valer.
    function onTick(nowSeconds as Number) as Void {
        if (state != GuidanceState.ARRIVED && nowSeconds - lastFixSeconds > GPS_LOST_SECONDS) {
            state = GuidanceState.NO_GPS;
        }
    }

    // Quanto o ciclista andou na rota desde onde largou, que não é o início quando ele largou do meio dela.
    function doneMeters() as Number {
        var done = progress.along - startMeters;
        return done > 0.0f ? done.toNumber() : 0;
    }

    function remainingMeters() as Number {
        return (track.totalMeters() - progress.along).toNumber();
    }

    private function isArrived(x as Float, y as Float) as Boolean {
        if (state == GuidanceState.ARRIVED) {
            return true;
        }

        var last = track.pointCount - 1;
        var toEndX = track.pointsX[last] - x;
        var toEndY = track.pointsY[last] - y;
        var nearEnd = Math.sqrt(toEndX * toEndX + toEndY * toEndY) <= ARRIVAL_METERS;

        return nearEnd && progress.along >= track.totalMeters() * ARRIVAL_PROGRESS;
    }

    // O índice só anda para a frente com o progresso. Só recua se o progresso recuar bem mais que o ruído do GPS, como
    // ao reencontrar a rota, para a seta não voltar à curva que acabou de ficar para trás.
    private function chooseTarget() as Void {
        var count = track.maneuverPoints.size();
        while (nextManeuver > 0 && track.maneuverMeters(nextManeuver - 1) > progress.along + PASSED_HYSTERESIS_METERS) {
            nextManeuver--;
        }

        while (nextManeuver < count && track.maneuverMeters(nextManeuver) + PASSED_MARGIN_METERS <= progress.along) {
            nextManeuver++;
        }

        describeTarget(count);
    }

    private function describeTarget(count as Number) as Void {
        if (nextManeuver >= count) {
            kind = ManeuverKind.ARRIVE;
            meters = remainingMeters();
            streetName = "";
            return;
        }

        kind = track.maneuverKinds[nextManeuver];
        var remaining = track.maneuverMeters(nextManeuver) - progress.along;
        meters = remaining > 0.0f ? remaining.toNumber() : 0;
        streetName = nextManeuver < track.streets.size() ? track.streets[nextManeuver] : "";
    }

    // Mudo, o aviso não conta como dado: quem pausa a 90 m da curva ainda ouve o de 30 m ao voltar.
    private function raiseAlert() as Void {
        if (kind == ManeuverKind.ARRIVE || isMuted) {
            return;
        }

        if (meters <= nearAlertMeters && nearAlerted < nextManeuver) {
            alert = GuidanceAlert.NEAR;
            nearAlerted = nextManeuver;
            farAlerted = nextManeuver;
        } else if (meters <= farAlertMeters && farAlerted < nextManeuver) {
            alert = GuidanceAlert.FAR;
            farAlerted = nextManeuver;
        }
    }
}
