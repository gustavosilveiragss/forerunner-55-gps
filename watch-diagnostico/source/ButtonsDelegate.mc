import Toybox.Lang;
import Toybox.WatchUi;

class ButtonsDelegate extends WatchUi.BehaviorDelegate {
    private var page as ButtonsPage;

    function initialize(owner as ButtonsPage) {
        BehaviorDelegate.initialize();
        page = owner;
    }

    function onKeyPressed(evt as WatchUi.KeyEvent) as Boolean {
        page.note("v " + KeyNames.of(evt.getKey()));
        return false;
    }

    function onKeyReleased(evt as WatchUi.KeyEvent) as Boolean {
        page.note("^ " + KeyNames.of(evt.getKey()));
        return false;
    }

    function onSelect() as Boolean {
        return behavior("onSelect");
    }

    function onBack() as Boolean {
        return behavior("onBack");
    }

    function onNextPage() as Boolean {
        return behavior("onNextPage");
    }

    function onPreviousPage() as Boolean {
        return behavior("onPrevPage");
    }

    function onMenu() as Boolean {
        return behavior("onMenu");
    }

    private function behavior(name as String) as Boolean {
        page.note("> " + name);
        return true;
    }
}
