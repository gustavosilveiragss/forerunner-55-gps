import Toybox.Lang;
import Toybox.WatchUi;

// Encerrar a pedalada: uma única pergunta com Continuar, Salvar e Descartar. BACK nela equivale a Continuar.
module EndRide {
    function ask(ride as Ride) as Void {
        var menu = new WatchUi.Menu2({ :title => Text.load(Rez.Strings.EndTitle) });
        menu.addItem(new WatchUi.MenuItem(Text.load(Rez.Strings.EndContinue), null, :resume, null));
        menu.addItem(new WatchUi.MenuItem(Text.load(Rez.Strings.EndSave), null, :save, null));
        menu.addItem(
            new WatchUi.MenuItem(
                Text.load(Rez.Strings.EndDiscard),
                Text.load(Rez.Strings.EndDiscardHint),
                :discard,
                null
            )
        );
        WatchUi.pushView(menu, new EndRideDelegate(ride), WatchUi.SLIDE_UP);
    }
}

class EndRideDelegate extends WatchUi.Menu2InputDelegate {
    private var ride as Ride;

    function initialize(current as Ride) {
        Menu2InputDelegate.initialize();
        ride = current;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var choice = item.getId();
        if (choice == :resume) {
            WatchUi.popView(WatchUi.SLIDE_DOWN);
            return;
        }

        ride.finish(choice == :save);
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_DOWN);
    }
}
