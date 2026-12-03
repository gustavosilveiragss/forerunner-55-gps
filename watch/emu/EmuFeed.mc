import Toybox.Lang;
import Toybox.Math;
import Toybox.Position;
import Toybox.System;
import Toybox.Timer;

// Entrega ao GpsReceiver uma posição por segundo, de um ciclista que espera na largada e depois percorre a rota
// decodificada. Antes da primeira posição não entrega nada, como o relógio faz numa partida fria.
class EmuFeed {
    const TICK_MILLISECONDS = 1000;
    const NOISE_SPAN = 5;
    const NOISE_CENTER = 2;
    const DETOUR_RAMP_METERS = 30.0f;
    const FLAP_PERIOD_SECONDS = 10;
    const FLAP_GOOD_SECONDS = 3;
    const METERS_PER_MICRODEGREE = 0.11119508d;
    const RADIANS_PER_MICRODEGREE = 1.7453293e-8d;
    const MICRODEGREES_PER_DEGREE = 1000000.0d;
    const FULL_TURN = 6.2831855f;

    private var receiver as GpsReceiver;
    private var scenario as EmuScenario;
    private var track as Track?;
    private var timer as Timer.Timer = new Timer.Timer();
    private var second as Number = 0;
    private var traveled as Float = 0.0f;
    private var startMeters as Float = 0.0f;
    private var frozen as Array<Double>? = null;

    function initialize(target as GpsReceiver, slot as Number) {
        receiver = target;
        scenario = EmuScenarios.build(slot);
        track = decode(slot);
        startMeters = startOf(track);
        traveled = startMeters;
        Math.srand(slot);
        timer.start(method(:onTick), TICK_MILLISECONDS, true);
        Log.write("emu", "roteiro slot=" + slot + " frio=" + scenario.coldSeconds + " rota=" + (track != null ? 1 : 0));
    }

    function stop() as Void {
        timer.stop();
    }

    function onTick() as Void {
        second++;
        var route = track;
        var sinceFirst = second - scenario.coldSeconds;

        if (route == null || sinceFirst <= 0) {
            return;
        }

        if (sinceFirst > scenario.moveDelaySeconds) {
            traveled = smaller(route.totalMeters(), traveled + scenario.speed);
        }

        var arrived = traveled >= route.totalMeters();
        var quality = qualityAt(sinceFirst);
        var speed = sinceFirst > scenario.moveDelaySeconds && !arrived ? scenario.speed : 0.0f;
        var heading = headingAt(route, traveled);
        var degrees = quality == Position.QUALITY_LAST_KNOWN ? frozen : degreesAt(route, traveled, heading);

        if (quality != Position.QUALITY_LAST_KNOWN) {
            frozen = degrees;
        }

        receiver.accept(quality, degrees, heading, speed, System.getTimer());
    }

    private function decode(slot as Number) as Track? {
        var builder = RouteLoader.begin(slot);

        if (builder == null) {
            return null;
        }

        builder.step(RouteFormat.MAX_BYTES);
        return builder.result();
    }

    private function startOf(route as Track?) as Float {
        return route == null ? 0.0f : (route.totalMeters() * scenario.startPercent) / 100.0f;
    }

    private function qualityAt(sinceFirst as Number) as Number {
        var tunnelTime = sinceFirst - scenario.moveDelaySeconds - scenario.tunnelAfterMoveSeconds;
        var inTunnel = scenario.tunnelAfterMoveSeconds >= 0 && tunnelTime >= 0 && tunnelTime < scenario.tunnelSeconds;

        if (inTunnel) {
            return Position.QUALITY_LAST_KNOWN;
        }

        if (sinceFirst <= scenario.flapSeconds) {
            return sinceFirst % FLAP_PERIOD_SECONDS < FLAP_GOOD_SECONDS ? Position.QUALITY_GOOD : Position.QUALITY_POOR;
        }

        return Position.QUALITY_GOOD;
    }

    // Índice do trecho que contém a distância percorrida.
    private function segmentAt(route as Track, distance as Float) as Number {
        var last = route.pointCount - 2;
        var index = 0;

        while (index < last && route.distances[index + 1] < distance) {
            index++;
        }

        return index;
    }

    // Rumo do trecho atual, em radianos a partir do norte no sentido horário, como o do Position.
    private function headingAt(route as Track, distance as Float) as Float {
        var index = segmentAt(route, distance);
        var east = route.pointsX[index + 1] - route.pointsX[index];
        var north = route.pointsY[index + 1] - route.pointsY[index];
        var heading = Math.atan2(east, north).toFloat();

        return heading < 0.0f ? heading + FULL_TURN : heading;
    }

    private function degreesAt(route as Track, distance as Float, heading as Float) as Array<Double> {
        var index = segmentAt(route, distance);
        var span = route.distances[index + 1] - route.distances[index];
        var along = span > 0.0f ? (distance - route.distances[index]) / span : 0.0f;
        var east = Math.sin(heading) as Float;
        var north = Math.cos(heading) as Float;
        var offset = detourOffset(route, distance) + startOffset(distance);
        var x = route.pointsX[index] + (route.pointsX[index + 1] - route.pointsX[index]) * along + north * offset;
        var y = route.pointsY[index] + (route.pointsY[index + 1] - route.pointsY[index]) * along - east * offset;

        return toDegrees(x + noise(), y + noise());
    }

    private function smaller(first as Float, second as Float) as Float {
        return first < second ? first : second;
    }

    private function noise() as Float {
        return ((Math.rand() % NOISE_SPAN) - NOISE_CENTER).toFloat();
    }

    // Afasta o ciclista da rota, à direita, no trecho do roteiro, com rampa para não teletransportar.
    private function detourOffset(route as Track, distance as Float) as Float {
        if (scenario.detourFromPercent < 0) {
            return 0.0f;
        }

        var from = (route.totalMeters() * scenario.detourFromPercent) / 100.0f;
        var to = (route.totalMeters() * scenario.detourToPercent) / 100.0f;
        var ramp = smaller((distance - from) / DETOUR_RAMP_METERS, (to - distance) / DETOUR_RAMP_METERS);

        return scenario.detourMeters * (ramp < 0.0f ? 0.0f : smaller(1.0f, ramp));
    }

    // O afastamento da largada encolhe até zero ao longo dos primeiros metros pedalados.
    private function startOffset(distance as Float) as Float {
        var left = 1.0f - (distance - startMeters) / scenario.rejoinMeters;
        return scenario.startOffsetMeters * (left < 0.0f ? 0.0f : left);
    }

    private function toDegrees(x as Float, y as Float) as Array<Double> {
        var originLat = EmuRoute.ORIGIN_LAT_MICRODEGREES;
        var originLon = EmuRoute.ORIGIN_LON_MICRODEGREES;
        var metersPerLon = METERS_PER_MICRODEGREE * Math.cos(originLat * RADIANS_PER_MICRODEGREE);
        var lat = (originLat + y / METERS_PER_MICRODEGREE) / MICRODEGREES_PER_DEGREE;
        var lon = (originLon + x / metersPerLon) / MICRODEGREES_PER_DEGREE;

        return [lat, lon] as Array<Double>;
    }
}
