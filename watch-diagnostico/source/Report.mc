import Toybox.Lang;
import Toybox.WatchUi;

class Report {
    var title as String;
    var lines as Array<String> = [] as Array<String>;
    var firstLine as Number = 0;
    var shows as Number = 0;
    var hides as Number = 0;

    function initialize(reportTitle as String) {
        title = reportTitle;
    }

    function add(line as String) as Void {
        lines.add(line);
        WatchUi.requestUpdate();
    }

    function replace(newLines as Array<String>) as Void {
        lines = newLines;
        WatchUi.requestUpdate();
    }

    function scroll(step as Number) as Void {
        var last = lines.size() - 1;
        firstLine = firstLine + step;
        firstLine = firstLine < 0 ? 0 : firstLine;
        firstLine = firstLine > last ? (last < 0 ? 0 : last) : firstLine;
        WatchUi.requestUpdate();
    }
}
