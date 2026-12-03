import Toybox.Lang;
import Toybox.Position;
import Toybox.System;

// Liga o GPS (com Galileo quando o relógio permite) e guarda a última posição. Quem estiver na tela escuta pelo
// listener, que troca de dono quando a tela muda.
class GpsReceiver {
    const MICRODEGREES_PER_DEGREE = 1000000;

    public var fix as GpsFix = new GpsFix();
    public var accuracy as Number = Position.QUALITY_NOT_AVAILABLE;
    public var hasUsableFix as Boolean = false;
    public var positionCount as Number = 0;

    private var listener as Method?;
    private var lastUsableAtMilliseconds as Number? = null;
    private var lastEventAtMilliseconds as Number? = null;

    function listen(callback as Method?) as Void {
        listener = callback;
    }

    function start() as Void {
        if (Emu.ACTIVE) {
            Emu.startGps(self);
            Log.write("gps", "start emulado");
            return;
        }

        var options = { :acquisitionType => Position.LOCATION_CONTINUOUS };
        var hasGalileo =
            Position has :hasConfigurationSupport &&
            Position.hasConfigurationSupport(Position.CONFIGURATION_GPS_GALILEO);

        if (hasGalileo) {
            options[:configuration] = Position.CONFIGURATION_GPS_GALILEO;
        }

        Position.enableLocationEvents(options, method(:onPosition));
        Log.write("gps", "start galileo=" + (hasGalileo ? 1 : 0));
    }

    function stop() as Void {
        Log.write("gps", "stop positions=" + positionCount);
        listener = null;

        if (Emu.ACTIVE) {
            Emu.stopGps();
            return;
        }

        Position.enableLocationEvents(Position.LOCATION_DISABLE, method(:onPosition));
    }

    function onPosition(info as Position.Info) as Void {
        var reported = info.accuracy as Number?;
        var location = info.position;
        var degrees = location == null ? null : location.toDegrees();
        var quality = reported == null ? Position.QUALITY_NOT_AVAILABLE : reported;

        accept(quality, degrees, info.heading as Float?, info.speed as Float?, System.getTimer());
    }

    // Uma posição já em graus. É por aqui que a emulação entrega posições no lugar do Position.
    function accept(
        quality as Number,
        degrees as Array<Double>?,
        heading as Float?,
        speed as Float?,
        nowMilliseconds as Number
    ) as Void {
        positionCount++;
        lastEventAtMilliseconds = nowMilliseconds;
        var previousAccuracy = accuracy;
        var wasUsable = hasUsableFix;

        accuracy = quality;
        hasUsableFix = StartGate.isUsable(quality) && degrees != null;
        noteChange(wasUsable, previousAccuracy);

        if (degrees != null && hasUsableFix) {
            fix.latMicrodegrees = (degrees[0] * MICRODEGREES_PER_DEGREE).toNumber();
            fix.lonMicrodegrees = (degrees[1] * MICRODEGREES_PER_DEGREE).toNumber();
            fix.setHeading(heading, speed);
            lastUsableAtMilliseconds = nowMilliseconds;
        }

        var callback = listener;
        if (callback != null) {
            callback.invoke();
        }
    }

    // A qualidade oscila de uma posição para outra. Uma posição usável recente ainda vale, para a largada não piscar.
    function hasRecentFix(nowMilliseconds as Number, graceMilliseconds as Number) as Boolean {
        var usableAt = lastUsableAtMilliseconds;
        return usableAt != null && nowMilliseconds - usableAt <= graceMilliseconds;
    }

    // Qualquer posição, boa ou fraca. Sem isso a última qualidade conhecida ficaria valendo para sempre.
    function hasRecentEvent(nowMilliseconds as Number, graceMilliseconds as Number) as Boolean {
        var eventAt = lastEventAtMilliseconds;
        return eventAt != null && nowMilliseconds - eventAt <= graceMilliseconds;
    }

    // O diário registra só as trocas de qualidade ou de uso, para não repetir uma linha por posição.
    private function noteChange(wasUsable as Boolean, previousAccuracy as Number) as Void {
        if (wasUsable != hasUsableFix || previousAccuracy != accuracy) {
            Log.write(
                "gps",
                "q=" + previousAccuracy + ">" + accuracy + " usable=" + (hasUsableFix ? 1 : 0) + " n=" + positionCount
            );
        }
    }
}
