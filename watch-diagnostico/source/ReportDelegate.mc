import Toybox.Lang;
import Toybox.WatchUi;

class ReportDelegate extends WatchUi.BehaviorDelegate {
    private var report as Report;
    private var closeHandler as (Method() as Void)?;
    private var selectHandler as (Method() as Void)?;

    function initialize(shown as Report, onClose as (Method() as Void)?, onSelectPress as (Method() as Void)?) {
        BehaviorDelegate.initialize();
        report = shown;
        closeHandler = onClose;
        selectHandler = onSelectPress;
    }

    function onNextPage() as Boolean {
        report.scroll(1);
        return true;
    }

    function onPreviousPage() as Boolean {
        report.scroll(-1);
        return true;
    }

    function onSelect() as Boolean {
        var handler = selectHandler;
        if (handler == null) {
            return false;
        }

        handler.invoke();
        return true;
    }

    function onBack() as Boolean {
        var handler = closeHandler;
        if (handler != null) {
            handler.invoke();
        }

        return false;
    }
}
