import Toybox.Lang;

// Tempo de pedalada: desde a largada, sem contar as pausas.
class RideClock {
    private var startedAt as Number;
    private var pausedAt as Number? = null;
    private var pausedTotal as Number = 0;

    function initialize(nowSeconds as Number) {
        startedAt = nowSeconds;
    }

    function isPaused() as Boolean {
        return pausedAt != null;
    }

    function pause(nowSeconds as Number) as Void {
        if (pausedAt == null) {
            pausedAt = nowSeconds;
        }
    }

    function resume(nowSeconds as Number) as Void {
        var since = pausedAt;
        if (since != null) {
            pausedTotal += nowSeconds - since;
            pausedAt = null;
        }
    }

    function elapsedSeconds(nowSeconds as Number) as Number {
        var since = pausedAt;
        var end = since == null ? nowSeconds : since;
        return end - startedAt - pausedTotal;
    }
}
