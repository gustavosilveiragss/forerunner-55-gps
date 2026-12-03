import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;

const TICK_PERIOD_MS = 1000;
const TICK_SAVE_EVERY = 5;

class TickMonitor {
    var ticks as Number = 0;
    var maxGapMs as Number = 0;
    private var timer as Timer.Timer = new Timer.Timer();
    private var lastAt as Number = 0;
    private var listener as (Method() as Void);

    function initialize(onTick as (Method() as Void)) {
        listener = onTick;
    }

    function start() as Void {
        lastAt = System.getTimer();
        timer.start(method(:onTimer), TICK_PERIOD_MS, true);
    }

    function stop() as Void {
        timer.stop();
    }

    function onTimer() as Void {
        var now = System.getTimer();
        var gap = now - lastAt;
        lastAt = now;
        maxGapMs = gap > maxGapMs ? gap : maxGapMs;
        ticks++;
        if (ticks % TICK_SAVE_EVERY == 0) {
            TickLog.save(ticks);
        }

        listener.invoke();
    }
}
