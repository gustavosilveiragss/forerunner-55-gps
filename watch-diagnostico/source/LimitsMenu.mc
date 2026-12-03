import Toybox.Lang;
import Toybox.WatchUi;

module LimitsMenu {
    function build() as WatchUi.Menu2 {
        var menu = new WatchUi.Menu2({ :title => "Limites" });
        menu.addItem(new WatchUi.MenuItem("Memória", null, :memory, null));
        menu.addItem(new WatchUi.MenuItem("Storage", null, :storage, null));
        menu.addItem(new WatchUi.MenuItem("Rede", null, :network, null));
        menu.addItem(new WatchUi.MenuItem("Gravação", null, :recording, null));
        menu.addItem(new WatchUi.MenuItem("Botões", null, :buttons, null));
        menu.addItem(new WatchUi.MenuItem("Tela parada", null, :screen, null));
        menu.addItem(new WatchUi.MenuItem("Vibração e luz", null, :attention, null));
        return menu;
    }

    function pushReport(report as Report) as Void {
        WatchUi.pushView(new ReportView(report), new ReportDelegate(report, null, null), WatchUi.SLIDE_LEFT);
    }
}

class LimitsMenuDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id == :memory) {
            var report = new Report("Memória");
            MemoryProbe.run(report);
            LimitsMenu.pushReport(report);
            return;
        }

        if (id == :storage) {
            (new StoragePage()).open();
            return;
        }

        if (id == :network) {
            (new NetworkPage()).open();
            return;
        }

        openPage(id);
    }

    private function openPage(id as Object?) as Void {
        if (id == :recording) {
            (new RecordingPage()).open();
            return;
        }

        if (id == :buttons) {
            (new ButtonsPage()).open();
            return;
        }

        if (id == :screen) {
            (new ScreenPage()).open();
            return;
        }

        WatchUi.pushView(AttentionMenu.build(), new AttentionDelegate(), WatchUi.SLIDE_LEFT);
    }
}
