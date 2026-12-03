import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

class ScreenPage {
    private var report as Report = new Report("Tela parada");
    private var monitor as TickMonitor;
    private var previousLines as Array<String> = TickLog.previous();

    function initialize() {
        monitor = new TickMonitor(method(:refresh));
    }

    function open() as Void {
        refresh();
        monitor.start();
        WatchUi.pushView(new ReportView(report), new ReportDelegate(report, method(:close), null), WatchUi.SLIDE_LEFT);
    }

    function close() as Void {
        monitor.stop();
    }

    function refresh() as Void {
        report.replace(PageLines.clock(monitor, report).addAll(previousLines));
    }
}
