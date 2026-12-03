import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Painel do UP: horário, tempo de pedalada e quilômetros feitos e que faltam. Volta sozinho para a navegação depois de
// alguns segundos.
module InfoPanel {
    function open(ride as Ride) as Void {
        WatchUi.pushView(new InfoPanelView(ride), new InfoPanelDelegate(), WatchUi.SLIDE_IMMEDIATE);
    }
}

class InfoPanelView extends WatchUi.View {
    private var ride as Ride;

    function initialize(current as Ride) {
        View.initialize();
        ride = current;
    }

    function onShow() as Void {
        ride.showPanel();
    }

    function onHide() as Void {
        ride.hidePanel();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var now = System.getClockTime();

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_WHITE);
        dc.clear();
        drawCell(
            dc,
            PanelLayout.LEFT_X,
            PanelLayout.TOP_LABEL_Y,
            Rez.Strings.PanelClock,
            DurationText.clock(now.hour, now.min)
        );
        drawCell(
            dc,
            PanelLayout.RIGHT_X,
            PanelLayout.TOP_LABEL_Y,
            Rez.Strings.PanelElapsed,
            DurationText.format(ride.elapsedSeconds())
        );
        drawCell(
            dc,
            PanelLayout.LEFT_X,
            PanelLayout.BOTTOM_LABEL_Y,
            Rez.Strings.PanelDone,
            Distance.formatShort(ride.guidance.doneMeters())
        );
        drawCell(
            dc,
            PanelLayout.RIGHT_X,
            PanelLayout.BOTTOM_LABEL_Y,
            Rez.Strings.PanelRemaining,
            Distance.formatShort(ride.guidance.remainingMeters())
        );
    }

    // O valor fica abaixo do rótulo, à distância fixa de PanelLayout.
    private function drawCell(
        dc as Graphics.Dc,
        centerX as Number,
        labelY as Number,
        label as ResourceId,
        value as String
    ) as Void {
        var centered = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.drawText(centerX, labelY, PanelLayout.LABEL_FONT, Text.load(label), centered);
        dc.drawText(centerX, labelY + PanelLayout.VALUE_OFFSET_Y, PanelLayout.VALUE_FONT, value, centered);
    }
}

class InfoPanelDelegate extends WatchUi.BehaviorDelegate {
    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onPreviousPage() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        return true;
    }

    function onBack() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        return true;
    }
}
