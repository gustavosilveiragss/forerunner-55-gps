import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class LimitsApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function onStop(state as Dictionary?) as Void {
        TickLog.markClean();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        return [LimitsMenu.build(), new LimitsMenuDelegate()];
    }
}
