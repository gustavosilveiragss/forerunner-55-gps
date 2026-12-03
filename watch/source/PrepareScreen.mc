import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Position;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Preparo: decodifica a rota enquanto o GPS busca satélites. A largada só abre com sinal usável perto do início.
module PrepareScreen {
    function open(slot as Number) as Void {
        var view = new PrepareView(slot);
        WatchUi.pushView(view, new PrepareDelegate(view), WatchUi.SLIDE_LEFT);
    }
}

class PrepareView extends WatchUi.View {
    const CHUNK_POINTS = 50;
    const CHUNK_MILLISECONDS = 50;
    const SEARCH_TICK_MILLISECONDS = 1000;
    const SEARCH_LOG_SECONDS = 5;
    const MILLISECONDS_PER_SECOND = 1000;

    private var slot as Number;
    private var receiver as GpsReceiver = new GpsReceiver();
    private var timer as Timer.Timer = new Timer.Timer();
    private var searchTimer as Timer.Timer = new Timer.Timer();
    private var builder as TrackBuilder?;
    private var track as Track? = null;
    private var status as Number = StartGate.SEARCHING;
    private var metersFromStart as Number = 0;
    private var metersFromRoute as Number = 0;
    private var startAlong as Float = 0.0f;
    private var locator as RouteLocator? = null;
    private var decodeStartedAt as Number = 0;
    private var decodeSteps as Number = 0;
    private var loggedStatus as Number = -1;
    private var searchStartedAt as Number = 0;
    private var nextSearchLogSeconds as Number = SEARCH_LOG_SECONDS;
    private var hasVibratedReady as Boolean = false;

    function initialize(slotNumber as Number) {
        View.initialize();
        slot = slotNumber;
        Log.write("prep", "open slot=" + slotNumber + " free=" + System.getSystemStats().freeMemory);
        builder = RouteLoader.begin(slot);
        Emu.opened(slot);

        receiver.listen(method(:onFix));
        receiver.start();
        searchStartedAt = System.getTimer();
        searchTimer.start(method(:onSearchTick), SEARCH_TICK_MILLISECONDS, true);

        if (builder != null) {
            decodeStartedAt = System.getTimer();
            timer.start(method(:onChunk), CHUNK_MILLISECONDS, true);
        }
    }

    function onChunk() as Void {
        var pending = builder;
        decodeSteps++;

        if (pending != null && pending.step(CHUNK_POINTS)) {
            var decoded = pending.result();
            track = decoded;
            locator = new RouteLocator(decoded);
            loadStreets(decoded);

            builder = null;
            timer.stop();
            logDecoded();
            refreshStatus();
        }

        WatchUi.requestUpdate();
    }

    // Uma vez por segundo: atualiza a espera na tela e deixa o fim da tolerância valer sem precisar de posição nova.
    function onSearchTick() as Void {
        locateStep();
        refreshStatus();

        if (status == StartGate.SEARCHING) {
            logSearch();
            WatchUi.requestUpdate();
        }
    }

    function onFix() as Void {
        refreshStatus();
        WatchUi.requestUpdate();
    }

    // Só sai da preparação para a pedalada quando a largada está liberada.
    function begin() as Void {
        var route = track;
        Log.write(
            "prep",
            "start pressed ready=" +
                (StartGate.canStart(status) ? 1 : 0) +
                " status=" +
                status +
                " from=" +
                startAlong.toNumber()
        );

        if (route == null || !StartGate.canStart(status)) {
            return;
        }

        release();
        var ride = new Ride(route, receiver, startAlong);
        WatchUi.switchToView(new RideView(ride), new RideDelegate(ride), WatchUi.SLIDE_IMMEDIATE);
    }

    function close() as Void {
        Log.write("prep", "close");
        Log.shared.flush();
        release();
        receiver.stop();
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }

    // O limite de timers do app é pequeno e a pedalada precisa dos seus: nada do preparo pode seguir vivo depois dele.
    private function release() as Void {
        timer.stop();
        searchTimer.stop();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_WHITE);
        dc.clear();

        if (track == null) {
            var message = builder == null ? Rez.Strings.PrepareInvalid : Rez.Strings.PrepareLoading;
            drawLines(dc, Text.load(message), "", "");
            return;
        }

        drawStatus(dc);
    }

    private function drawStatus(dc as Graphics.Dc) as Void {
        if (status == StartGate.READY) {
            drawLines(dc, Text.load(Rez.Strings.PrepareReady), Text.load(Rez.Strings.PrepareStart), startHint());
            return;
        }

        if (status == StartGate.FAR) {
            drawLines(
                dc,
                Text.load(Rez.Strings.PrepareFar),
                Distance.forDisplay(metersFromRoute),
                Text.load(Rez.Strings.PrepareFarHint)
            );
            return;
        }

        if (status == StartGate.LOCATING) {
            drawLines(dc, Text.load(Rez.Strings.PrepareLocating), "", "");
            return;
        }

        var seconds = Text.format(Rez.Strings.PrepareSeconds, [searchSeconds()] as Array<Number>);
        drawLines(dc, Text.load(Rez.Strings.PrepareSearching), seconds, hintText());
    }

    private function refreshStatus() as Void {
        var route = track;
        var now = System.getTimer();
        var hasFix = receiver.hasRecentFix(now, StartGate.FIX_GRACE_MILLISECONDS);
        if (hasFix) {
            searchStartedAt = now;
            nextSearchLogSeconds = SEARCH_LOG_SECONDS;
        }

        if (route != null && hasFix) {
            metersFromStart = StartGate.metersToStart(
                route,
                receiver.fix.latMicrodegrees,
                receiver.fix.lonMicrodegrees
            );
        }

        var finder = locator;
        var hasLocation = finder != null && finder.hasResult;
        if (finder != null && hasLocation) {
            metersFromRoute = finder.distanceMeters.toNumber();
            startAlong = finder.along;
        }

        startAlong = StartGate.startAlong(metersFromStart, startAlong);

        // Sem a rota decodificada não há distância ao início: pronto só vale com ela.
        status = StartGate.status(hasFix && route != null, metersFromStart, hasLocation ? metersFromRoute : null);
        logStatusChange();
    }

    // Uma varredura da rota por segundo. Fica no tick e não no callback do GPS para não rodar duas vezes por segundo.
    private function locateStep() as Void {
        var route = track;
        var finder = locator;
        var hasFix = receiver.hasRecentFix(System.getTimer(), StartGate.FIX_GRACE_MILLISECONDS);

        if (route == null || finder == null || !hasFix) {
            return;
        }

        finder.step(route.localX(receiver.fix.lonMicrodegrees), route.localY(receiver.fix.latMicrodegrees));
    }

    // Largando do meio da rota a tela diz de onde a pedalada retoma.
    private function startHint() as String {
        if (startAlong <= 0.0f) {
            return Text.load(Rez.Strings.PrepareStartHint);
        }

        return Text.load(Rez.Strings.PrepareResume) + " " + Distance.forDisplay(startAlong.toNumber());
    }

    // Os nomes só valem se houver um por curva. Se a conta não fecha, a rota segue sem eles.
    private function loadStreets(route as Track) as Void {
        var stored = RouteStore.streets(slot);
        if (stored.size() == route.maneuverPoints.size()) {
            route.streets = stored;
        }
    }

    // Só as trocas de situação entram no diário: sem sinal, longe do início e pronto.
    private function logStatusChange() as Void {
        if (status != loggedStatus) {
            loggedStatus = status;
            Log.write(
                "prep",
                "status=" +
                    status +
                    " q=" +
                    receiver.accuracy +
                    " toStart=" +
                    metersFromStart +
                    " route=" +
                    metersFromRoute +
                    " from=" +
                    startAlong.toNumber()
            );

            if (status == StartGate.READY && !hasVibratedReady) {
                hasVibratedReady = true;
                Vibration.ready();
            }
        }
    }

    // A espera sem posição não aparece nas trocas de qualidade, então o diário ganha uma linha a cada 5 s.
    private function logSearch() as Void {
        var seconds = searchSeconds();
        if (seconds < nextSearchLogSeconds) {
            return;
        }

        nextSearchLogSeconds = seconds + SEARCH_LOG_SECONDS;
        Log.write(
            "gps",
            "wait s=" + seconds + " q=" + receiver.accuracy + " n=" + receiver.positionCount + " hint=" + searchHint()
        );
    }

    // Segundos sem posição usável: contam desde a abertura e recomeçam quando a posição some e a tolerância vence.
    private function searchSeconds() as Number {
        return (System.getTimer() - searchStartedAt) / MILLISECONDS_PER_SECOND;
    }

    private function searchHint() as Number {
        var now = System.getTimer();
        var hasPoorPosition =
            receiver.accuracy == Position.QUALITY_POOR &&
            receiver.hasRecentEvent(now, StartGate.FIX_GRACE_MILLISECONDS);

        return StartGate.searchHint(searchSeconds(), hasPoorPosition);
    }

    private function logDecoded() as Void {
        var route = track;
        if (route == null) {
            return;
        }

        Log.write(
            "prep",
            "decoded points=" +
                route.pointCount +
                " maneuvers=" +
                route.maneuverPoints.size() +
                " meters=" +
                route.totalMeters().toNumber() +
                " streets=" +
                route.streets.size() +
                " steps=" +
                decodeSteps +
                " ms=" +
                (System.getTimer() - decodeStartedAt) +
                " free=" +
                System.getSystemStats().freeMemory
        );
    }

    private function hintText() as String {
        var hint = searchHint();

        if (hint == StartGate.HINT_WEAK) {
            return Text.load(Rez.Strings.HintWeak);
        }

        return Text.load(hint == StartGate.HINT_NONE ? Rez.Strings.HintNone : Rez.Strings.HintWait);
    }

    function drawLines(dc as Graphics.Dc, label as String, value as String, hint as String) as Void {
        var centered = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var centerX = dc.getWidth() / 2;

        dc.drawText(centerX, PrepareLayout.LABEL_Y, PrepareLayout.LABEL_FONT, label, centered);
        dc.drawText(centerX, PrepareLayout.VALUE_Y, PrepareLayout.VALUE_FONT, value, centered);
        dc.drawText(centerX, PrepareLayout.HINT_Y, PrepareLayout.HINT_FONT, hint, centered);
        dc.drawText(
            centerX,
            PrepareLayout.BACK_HINT_Y,
            PrepareLayout.HINT_FONT,
            Text.load(Rez.Strings.PrepareBackHint),
            centered
        );
    }
}

class PrepareDelegate extends WatchUi.BehaviorDelegate {
    private var view as PrepareView;

    function initialize(preparing as PrepareView) {
        BehaviorDelegate.initialize();
        view = preparing;
    }

    function onSelect() as Boolean {
        view.begin();
        return true;
    }

    function onBack() as Boolean {
        view.close();
        return true;
    }
}
