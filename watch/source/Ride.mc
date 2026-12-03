import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Timer;
import Toybox.WatchUi;

// A pedalada em andamento: navegação, cronômetro, gravação e vibração, ligados ao GPS. As telas só leem daqui.
class Ride {
    const TICK_MILLISECONDS = 1000;
    const PANEL_VISIBLE_SECONDS = 5;

    public var guidance as Guidance;
    public var clock as RideClock;
    public var heading as HeadingKeeper = new HeadingKeeper();
    public var locator as RouteLocator;

    private var receiver as GpsReceiver;
    private var recorder as Recorder = new Recorder();
    private var timer as Timer.Timer = new Timer.Timer();
    private var trace as RideTrace = new RideTrace();
    private var panelSecondsLeft as Number = 0;
    private var isMapOpen as Boolean = false;

    function initialize(route as Track, gps as GpsReceiver, startAlong as Float) {
        var now = nowSeconds();
        guidance = new Guidance(route, now);
        guidance.startAt(startAlong);
        locator = new RouteLocator(route);
        clock = new RideClock(now);
        receiver = gps;
        ActiveRide.current = self;
        applyActivity();

        var isRecording = recorder.start();
        receiver.listen(method(:onFix));
        timer.start(method(:onTick), TICK_MILLISECONDS, true);
        Log.write(
            "ride",
            "start activity=" +
                Activities.current +
                " from=" +
                startAlong.toNumber() +
                " points=" +
                route.pointCount +
                " maneuvers=" +
                route.maneuverPoints.size() +
                " meters=" +
                route.totalMeters().toNumber() +
                " recorder=" +
                (isRecording ? 1 : 0) +
                " free=" +
                System.getSystemStats().freeMemory
        );
    }

    // O tipo de atividade não muda durante a pedalada: o menu de configurações só abre na lista de rotas.
    private function applyActivity() as Void {
        var activity = Activities.current;
        guidance.farAlertMeters = Activities.farAlertMeters(activity);
        guidance.nearAlertMeters = Activities.nearAlertMeters(activity);
        receiver.fix.minHeadingSpeed = Activities.minHeadingSpeed(activity);
    }

    function nowSeconds() as Number {
        return Time.now().value();
    }

    // Uma exceção aqui derrubaria o app no meio da pedalada. Vai para o diário e a pedalada continua.
    function onFix() as Void {
        try {
            handleFix();
        } catch (exception) {
            Log.write("error", "onFix " + exception.getErrorMessage());
        }

        WatchUi.requestUpdate();
    }

    private function handleFix() as Void {
        var now = nowSeconds();
        if (!receiver.hasUsableFix) {
            guidance.onTick(now);
            trace.onUnusable(receiver);
            return;
        }

        var startedAt = System.getTimer();
        guidance.isMuted = clock.isPaused();
        guidance.onFix(receiver.fix, now);
        heading.update(receiver.fix);
        var spent = System.getTimer() - startedAt;

        Vibration.play(guidance.alert);
        trace.afterFix(guidance, receiver, spent);
        recorder.record(guidance, spent);
    }

    function onTick() as Void {
        try {
            guidance.onTick(nowSeconds());
            trace.everySecond(elapsedSeconds(), clock.isPaused(), receiver, guidance);

            Log.shared.tick(nowSeconds());
            locateWhileMapIsOpen();
            closePanelWhenExpired();
        } catch (exception) {
            Log.write("error", "onTick " + exception.getErrorMessage());
        }

        WatchUi.requestUpdate();
    }

    // O mapa mostra a volta à rota: a varredura da rota inteira só roda enquanto ele está aberto.
    function showMap() as Void {
        isMapOpen = true;
        locator.forget();
        Log.write("map", "open off=" + guidance.offMeters + " state=" + guidance.state);
    }

    function hideMap() as Void {
        isMapOpen = false;
        Log.write("map", "close");
    }

    private function locateWhileMapIsOpen() as Void {
        if (isMapOpen && guidance.state != GuidanceState.NO_GPS) {
            locator.step(guidance.localX, guidance.localY);
        }
    }

    // O painel do UP não tem timer próprio: o limite de timers do aplicativo é pequeno.
    function showPanel() as Void {
        panelSecondsLeft = PANEL_VISIBLE_SECONDS;
    }

    function hidePanel() as Void {
        panelSecondsLeft = 0;
    }

    private function closePanelWhenExpired() as Void {
        if (panelSecondsLeft == 0) {
            return;
        }

        panelSecondsLeft--;
        var isPanelOnTop = WatchUi.getCurrentView()[0] instanceof InfoPanelView;
        if (panelSecondsLeft == 0 && isPanelOnTop) {
            WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        }
    }

    function togglePause() as Void {
        var now = nowSeconds();
        if (clock.isPaused()) {
            clock.resume(now);
            recorder.resume();
        } else {
            clock.pause(now);
            recorder.pause();
        }

        Log.write(
            "ride",
            (clock.isPaused() ? "pause" : "resume") +
                " t=" +
                elapsedSeconds() +
                " al=" +
                guidance.progress.along.toNumber()
        );

        WatchUi.requestUpdate();
    }

    function elapsedSeconds() as Number {
        return clock.elapsedSeconds(nowSeconds());
    }

    function finish(save as Boolean) as Void {
        ActiveRide.current = null;
        timer.stop();
        receiver.stop();
        recorder.finish(save);
        Log.write(
            "ride",
            "finish save=" +
                (save ? 1 : 0) +
                " t=" +
                elapsedSeconds() +
                " al=" +
                guidance.progress.along.toNumber() +
                " remaining=" +
                guidance.remainingMeters() +
                " state=" +
                guidance.state
        );
        Log.shared.finish();
    }
}

// A pedalada em andamento, para o aplicativo salvá-la se o sistema o encerrar no meio.
module ActiveRide {
    var current as Ride? = null;
}
