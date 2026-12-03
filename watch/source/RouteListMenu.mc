import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

module RouteListMenu {
    const REFRESH_INDEX = RouteStore.SLOT_COUNT;
    const PAIRING_INDEX = RouteStore.SLOT_COUNT + 1;
    const MEMORY_INDEX = RouteStore.SLOT_COUNT + 2;
    const SETTINGS_INDEX = RouteStore.SLOT_COUNT + 3;
    const BYTES_PER_KILOBYTE = 1024;
    const MEMORY_STORAGE_KEY = "memoryLowest";

    // Menor memória livre vista na última atualização. Fica no Storage para aparecer já ao abrir o app.
    var lowestKnownBytes as Number = 0;

    function build() as WatchUi.Menu2 {
        loadLowestKnown();

        var menu = new WatchUi.Menu2({ :title => Text.load(Rez.Strings.AppName) });
        for (var slot = 1; slot <= RouteStore.SLOT_COUNT; slot++) {
            menu.addItem(new WatchUi.MenuItem(slotLabel(slot), null, slot, null));
        }

        menu.addItem(new WatchUi.MenuItem(Text.load(Rez.Strings.RefreshLabel), null, :refresh, null));
        menu.addItem(new WatchUi.MenuItem(Text.load(Rez.Strings.PairingLabel), null, :pairing, null));
        menu.addItem(new WatchUi.MenuItem(Text.load(Rez.Strings.MemoryLabel), memoryText(), :memory, null));
        menu.addItem(new WatchUi.MenuItem(Text.load(Rez.Strings.SettingsLabel), null, :settings, null));
        return menu;
    }

    function slotLabel(slot as Number) as String {
        var name = RouteStore.name(slot);
        return name == null ? Text.load(Rez.Strings.EmptySlot) : name;
    }

    // Depois de trocar o idioma: os rótulos fixos e os das vagas vêm de novo na língua escolhida.
    function relabel(menu as WatchUi.Menu2) as Void {
        relabelSlots(menu);
        setLabel(menu, REFRESH_INDEX, Text.load(Rez.Strings.RefreshLabel));
        setLabel(menu, PAIRING_INDEX, Text.load(Rez.Strings.PairingLabel));
        setLabel(menu, MEMORY_INDEX, Text.load(Rez.Strings.MemoryLabel));
        setSubLabel(menu, MEMORY_INDEX, memoryText());
        setLabel(menu, SETTINGS_INDEX, Text.load(Rez.Strings.SettingsLabel));
        WatchUi.requestUpdate();
    }

    function relabelSlots(menu as WatchUi.Menu2) as Void {
        for (var slot = 1; slot <= RouteStore.SLOT_COUNT; slot++) {
            setLabel(menu, slot - 1, slotLabel(slot));
        }
    }

    function show(menu as WatchUi.Menu2, status as String, lowestFreeBytes as Number) as Void {
        relabelSlots(menu);

        setSubLabel(menu, REFRESH_INDEX, status);
        if (lowestFreeBytes > 0 && lowestFreeBytes != lowestKnownBytes) {
            rememberLowest(lowestFreeBytes);
            setSubLabel(menu, MEMORY_INDEX, memoryText());
        }

        WatchUi.requestUpdate();
    }

    function loadLowestKnown() as Void {
        var stored = Application.Storage.getValue(MEMORY_STORAGE_KEY);
        lowestKnownBytes = stored instanceof Number && stored > 0 ? stored : 0;
    }

    function rememberLowest(bytes as Number) as Void {
        lowestKnownBytes = bytes;

        // Sem espaço no Storage o valor vale até fechar o app.
        try {
            Application.Storage.setValue(MEMORY_STORAGE_KEY, bytes);
        } catch (exception) {}
    }

    function memoryText() as String {
        if (lowestKnownBytes <= 0) {
            return Text.load(Rez.Strings.MemoryUnknown);
        }

        var kilobytes = lowestKnownBytes / BYTES_PER_KILOBYTE;
        return Text.format(Rez.Strings.MemoryLowest, [kilobytes] as Array<Number>);
    }

    function setLabel(menu as WatchUi.Menu2, index as Number, text as String) as Void {
        var item = menu.getItem(index);
        if (item != null) {
            item.setLabel(text);
        }
    }

    function setSubLabel(menu as WatchUi.Menu2, index as Number, text as String) as Void {
        var item = menu.getItem(index);
        if (item != null) {
            item.setSubLabel(text);
        }
    }
}

class RouteListDelegate extends WatchUi.Menu2InputDelegate {
    private var menu as WatchUi.Menu2;
    private var sync as RouteSync;

    function initialize(listMenu as WatchUi.Menu2) {
        Menu2InputDelegate.initialize();
        menu = listMenu;
        sync = new RouteSync(method(:onSyncStatus));
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        if (item.getId() == :refresh) {
            sync.start();
            return;
        }

        if (item.getId() == :pairing) {
            PairingScreen.open();
            return;
        }

        if (item.getId() == :settings) {
            SettingsMenu.open(menu);
            return;
        }

        var slot = item.getId();
        if (slot instanceof Number && RouteStore.name(slot) != null) {
            PrepareScreen.open(slot);
        }
    }

    function onSyncStatus(status as String) as Void {
        RouteListMenu.show(menu, status, sync.lowestFreeBytes());
    }
}
