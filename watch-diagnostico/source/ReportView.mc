import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

const REPORT_FONT = Graphics.FONT_XTINY;
const REPORT_TOP_MARGIN = 14;
const REPORT_BOTTOM_MARGIN = 22;

class ReportView extends WatchUi.View {
    private var report as Report;

    function initialize(shown as Report) {
        View.initialize();
        report = shown;
    }

    function onShow() as Void {
        report.shows++;
    }

    function onHide() as Void {
        report.hides++;
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_WHITE);
        dc.clear();

        var lineHeight = dc.getFontHeight(REPORT_FONT);
        var centerX = dc.getWidth() / 2;
        var rows = (dc.getHeight() - REPORT_TOP_MARGIN - REPORT_BOTTOM_MARGIN) / lineHeight;
        dc.drawText(centerX, REPORT_TOP_MARGIN, REPORT_FONT, report.title, Graphics.TEXT_JUSTIFY_CENTER);

        for (var row = 1; row < rows; row++) {
            var index = report.firstLine + row - 1;
            if (index >= report.lines.size()) {
                break;
            }

            var y = REPORT_TOP_MARGIN + lineHeight * row;
            dc.drawText(centerX, y, REPORT_FONT, report.lines[index], Graphics.TEXT_JUSTIFY_CENTER);
        }
    }
}
