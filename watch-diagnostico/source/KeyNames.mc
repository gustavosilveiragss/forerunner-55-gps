import Toybox.Lang;
import Toybox.WatchUi;

module KeyNames {
    function of(key as Number) as String {
        if (key == WatchUi.KEY_ENTER) {
            return "ENTER";
        }

        if (key == WatchUi.KEY_ESC) {
            return "ESC";
        }

        if (key == WatchUi.KEY_UP) {
            return "UP";
        }

        if (key == WatchUi.KEY_DOWN) {
            return "DOWN";
        }

        if (key == WatchUi.KEY_MENU) {
            return "MENU";
        }

        return "k" + key;
    }
}
