import Toybox.Lang;
import Toybox.WatchUi;

class RecordingDelegate extends WatchUi.BehaviorDelegate {
    private var page as RecordingPage;

    function initialize(owner as RecordingPage) {
        BehaviorDelegate.initialize();
        page = owner;
    }

    function onSelect() as Boolean {
        page.toggle();
        return true;
    }

    function onBack() as Boolean {
        if (!page.hasSession()) {
            page.close();
            return false;
        }

        var menu = new WatchUi.Menu2({ :title => "Encerrar?" });
        menu.addItem(new WatchUi.MenuItem("Salvar", null, :save, null));
        menu.addItem(new WatchUi.MenuItem("Descartar", null, :discard, null));
        menu.addItem(new WatchUi.MenuItem("Continuar", null, :keep, null));
        WatchUi.pushView(menu, new FinishDelegate(page), WatchUi.SLIDE_LEFT);
        return true;
    }
}

class FinishDelegate extends WatchUi.Menu2InputDelegate {
    private var page as RecordingPage;

    function initialize(owner as RecordingPage) {
        Menu2InputDelegate.initialize();
        page = owner;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id == :keep) {
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
            return;
        }

        page.finish(id == :save);
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
