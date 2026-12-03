import Toybox.Attention;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;

// O que o diário registra durante a pedalada: uma linha por posição nos primeiros segundos e a cada 5 depois, e na hora
// qualquer mudança de estado, aviso, busca longa ou posição lenta de processar. A cada 30 s sai um resumo de memória,
// bateria e GPS.
class RideTrace {
    const EVERY_FIX_UNTIL = 30;
    const SAMPLE_EVERY_FIXES = 5;
    const TENTHS_PER_UNIT = 10;
    const STATS_EVERY_SECONDS = 30;
    const SLOW_FIX_MILLISECONDS = 100;
    const DEGREES_PER_TURN = 360;
    const UNUSABLE_LOG_EVERY = 5;

    private var fixes as Number = 0;
    private var unusableFixes as Number = 0;
    private var slowestMilliseconds as Number = 0;
    private var slowestTraceMilliseconds as Number = 0;
    private var lastState as Number = -1;
    private var wasOffLine as Boolean = false;
    private var secondsSinceStats as Number = 0;

    // O diário também custa tempo e memória no callback do GPS, por isso o custo dele entra no resumo (trMs).
    function afterFix(guidance as Guidance, receiver as GpsReceiver, spentMilliseconds as Number) as Void {
        var startedAt = System.getTimer();
        record(guidance, receiver, spentMilliseconds);

        var traceMilliseconds = System.getTimer() - startedAt;
        if (traceMilliseconds > slowestTraceMilliseconds) {
            slowestTraceMilliseconds = traceMilliseconds;
        }
    }

    private function record(guidance as Guidance, receiver as GpsReceiver, spentMilliseconds as Number) as Void {
        fixes++;
        slowestMilliseconds = spentMilliseconds > slowestMilliseconds ? spentMilliseconds : slowestMilliseconds;

        var hasChanged = guidance.state != lastState;
        var isDetailed = fixes <= EVERY_FIX_UNTIL || fixes % SAMPLE_EVERY_FIXES == 0;
        var isNotable =
            hasChanged ||
            guidance.alert != GuidanceAlert.NONE ||
            guidance.progress.searchMode != SearchMode.NEAR ||
            spentMilliseconds >= SLOW_FIX_MILLISECONDS;

        noteState(guidance);

        if (isDetailed || isNotable) {
            Log.write("fix", describe(guidance, receiver, spentMilliseconds));
        }

        if (guidance.alert != GuidanceAlert.NONE) {
            var canVibrate = Attention has :vibrate;
            Log.write(
                "alert",
                "kind=" +
                    guidance.alert +
                    " maneuver=" +
                    guidance.kind +
                    " m=" +
                    guidance.meters +
                    " vibra=" +
                    canVibrate
            );
        }
    }

    private function noteState(guidance as Guidance) as Void {
        if (guidance.state != lastState) {
            Log.write("state", lastState + ">" + guidance.state + " off=" + guidance.offMeters);
            lastState = guidance.state;
        }

        var isOffLine = guidance.state == GuidanceState.NAVIGATING && guidance.offMeters > 0;
        if (isOffLine != wasOffLine) {
            Log.write("drift", (isOffLine ? "on" : "off") + " off=" + guidance.offMeters + " m=" + guidance.meters);
            wasOffLine = isOffLine;
        }
    }

    function onUnusable(receiver as GpsReceiver) as Void {
        unusableFixes++;

        if (unusableFixes % UNUSABLE_LOG_EVERY == 1) {
            Log.write("nofix", "n=" + unusableFixes + " q=" + receiver.accuracy);
        }
    }

    // O estado também muda pelo relógio, sem posição nova (Sem GPS), e essa troca precisa aparecer no diário.
    function everySecond(
        elapsedSeconds as Number,
        isPaused as Boolean,
        receiver as GpsReceiver,
        guidance as Guidance
    ) as Void {
        noteState(guidance);
        secondsSinceStats++;
        if (secondsSinceStats < STATS_EVERY_SECONDS) {
            return;
        }

        secondsSinceStats = 0;
        var stats = System.getSystemStats();
        Log.write(
            "stat",
            "t=" +
                elapsedSeconds +
                " fixes=" +
                fixes +
                " nofix=" +
                unusableFixes +
                " free=" +
                stats.freeMemory +
                " used=" +
                stats.usedMemory +
                " bat=" +
                stats.battery.toNumber() +
                " maxMs=" +
                slowestMilliseconds +
                " trMs=" +
                slowestTraceMilliseconds +
                " paused=" +
                (isPaused ? 1 : 0) +
                " q=" +
                receiver.accuracy
        );
        slowestMilliseconds = 0;
        slowestTraceMilliseconds = 0;
    }

    private function describe(guidance as Guidance, receiver as GpsReceiver, spentMilliseconds as Number) as String {
        var progress = guidance.progress;
        return (
            "n=" +
            fixes +
            " x=" +
            guidance.localX.toNumber() +
            " y=" +
            guidance.localY.toNumber() +
            " hd=" +
            headingDegrees(receiver.fix) +
            " sp=" +
            (receiver.fix.speed * TENTHS_PER_UNIT).toNumber() +
            " q=" +
            receiver.accuracy +
            " al=" +
            progress.along.toNumber() +
            " of=" +
            progress.offMeters.toNumber() +
            " st=" +
            guidance.state +
            " k=" +
            guidance.kind +
            " m=" +
            guidance.meters +
            " md=" +
            progress.searchMode +
            " sg=" +
            progress.scannedSegments +
            " ms=" +
            spentMilliseconds
        );
    }

    // Rumo em graus a partir do norte, no sentido horário, ou -1 quando o GPS não deu rumo.
    private function headingDegrees(fix as GpsFix) as Number {
        if (fix.headingEast == 0.0f && fix.headingNorth == 0.0f) {
            return -1;
        }

        var degrees = Math.toDegrees(Math.atan2(fix.headingEast, fix.headingNorth)).toNumber();
        return (degrees + DEGREES_PER_TURN) % DEGREES_PER_TURN;
    }
}
