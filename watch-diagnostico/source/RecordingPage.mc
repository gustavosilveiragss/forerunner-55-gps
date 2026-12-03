import Toybox.Activity;
import Toybox.ActivityRecording;
import Toybox.Lang;
import Toybox.Position;
import Toybox.WatchUi;

const RECORDING_QUALITY_NAMES = ["sem sinal", "ultimo", "fraco", "usavel", "bom"] as Array<String>;

class RecordingPage {
    private var report as Report = new Report("Gravação");
    private var monitor as TickMonitor;
    private var session as ActivityRecording.Session? = null;
    private var quality as Position.Quality = Position.QUALITY_NOT_AVAILABLE;
    private var gpsMode as String = "GPS";
    private var previousLines as Array<String> = TickLog.previous();

    function initialize() {
        monitor = new TickMonitor(method(:refresh));
    }

    function open() as Void {
        enableGps();
        refresh();
        monitor.start();
        WatchUi.pushView(new ReportView(report), new RecordingDelegate(self), WatchUi.SLIDE_LEFT);
    }

    function hasSession() as Boolean {
        return session != null;
    }

    function toggle() as Void {
        var current = session;
        if (current == null) {
            current = ActivityRecording.createSession({
                :name => "Bike GPS",
                :sport => Activity.SPORT_CYCLING,
                :subSport => Activity.SUB_SPORT_GENERIC,
            });
            session = current;
        }

        if (current.isRecording()) {
            current.stop();
        } else {
            current.start();
        }

        refresh();
    }

    function finish(save as Boolean) as Void {
        var current = session;
        if (current != null) {
            if (current.isRecording()) {
                current.stop();
            }

            if (save) {
                current.save();
            } else {
                current.discard();
            }

            session = null;
        }

        close();
    }

    function close() as Void {
        monitor.stop();
        Position.enableLocationEvents(Position.LOCATION_DISABLE, method(:onPosition));
    }

    function onPosition(info as Position.Info) as Void {
        var accuracy = info.accuracy;
        quality = (accuracy == null ? Position.QUALITY_NOT_AVAILABLE : accuracy) as Position.Quality;
    }

    function refresh() as Void {
        var current = session;
        var state = current == null ? "parado" : current.isRecording() ? "GRAVANDO" : "PAUSADO";
        var head =
            ["sessao " + state, "gps " + RECORDING_QUALITY_NAMES[quality as Number] + " " + gpsMode] as Array<String>;
        report.replace(head.addAll(PageLines.clock(monitor, report)).addAll(previousLines));
    }

    private function enableGps() as Void {
        var options = { :acquisitionType => Position.LOCATION_CONTINUOUS };
        if (
            Position has :hasConfigurationSupport &&
            Position.hasConfigurationSupport(Position.CONFIGURATION_GPS_GALILEO)
        ) {
            options[:configuration] = Position.CONFIGURATION_GPS_GALILEO;
            gpsMode = "GPS+GAL";
        }

        Position.enableLocationEvents(options, method(:onPosition));
    }
}
