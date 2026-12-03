import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

const BUTTONS_VISIBLE_EVENTS = 7;
const BUTTONS_IDLE_LIMIT_S = 12;
const BUTTONS_TICK_MS = 1000;

class ButtonsPage {
    private var report as Report = new Report("Botoes (sai em 12s)");
    private var events as Array<String> = [] as Array<String>;
    private var idleSeconds as Number = 0;
    private var timer as Timer.Timer = new Timer.Timer();

    function open() as Void {
        timer.start(method(:onTimer), BUTTONS_TICK_MS, true);
        WatchUi.pushView(new ReportView(report), new ButtonsDelegate(self), WatchUi.SLIDE_LEFT);
    }

    function note(event as String) as Void {
        idleSeconds = 0;
        events.add((System.getTimer() % 100000) + " " + event);

        if (events.size() > BUTTONS_VISIBLE_EVENTS) {
            events = events.slice(1, null) as Array<String>;
        }

        report.replace(events);
    }

    function onTimer() as Void {
        idleSeconds++;
        if (idleSeconds >= BUTTONS_IDLE_LIMIT_S) {
            timer.stop();
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
        }
    }
}
