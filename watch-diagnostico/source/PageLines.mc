import Toybox.Lang;
import Toybox.System;

module PageLines {
    function clock(monitor as TickMonitor, report as Report) as Array<String> {
        var time = System.getClockTime();
        return (
            [
                "hora " + time.hour.format("%02d") + ":" + time.min.format("%02d") + ":" + time.sec.format("%02d"),
                "ticks " + monitor.ticks,
                "maior gap " + monitor.maxGapMs + " ms",
                "show " + report.shows + " hide " + report.hides,
            ] as Array<String>
        );
    }
}
