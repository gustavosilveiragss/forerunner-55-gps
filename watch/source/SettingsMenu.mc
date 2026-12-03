import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Configurações: tipo de atividade e idioma. Cada uma abre uma lista de opções com a atual marcada.
module SettingsMenu {
    const ACTIVITY_INDEX = 0;
    const LANGUAGE_INDEX = 1;

    function open(listMenu as WatchUi.Menu2) as Void {
        var menu = new WatchUi.Menu2({ :title => Text.load(Rez.Strings.SettingsLabel) });
        menu.addItem(
            new WatchUi.MenuItem(
                Text.load(Rez.Strings.ActivityLabel),
                Activities.label(Activities.current),
                :activity,
                null
            )
        );
        menu.addItem(
            new WatchUi.MenuItem(Text.load(Rez.Strings.LanguageLabel), Text.load(Locale.nameId()), :language, null)
        );
        WatchUi.pushView(menu, new SettingsDelegate(menu, listMenu), WatchUi.SLIDE_LEFT);
    }

    function relabel(menu as WatchUi.Menu2) as Void {
        menu.setTitle(Text.load(Rez.Strings.SettingsLabel));
        RouteListMenu.setLabel(menu, ACTIVITY_INDEX, Text.load(Rez.Strings.ActivityLabel));
        RouteListMenu.setSubLabel(menu, ACTIVITY_INDEX, Activities.label(Activities.current));
        RouteListMenu.setLabel(menu, LANGUAGE_INDEX, Text.load(Rez.Strings.LanguageLabel));
        RouteListMenu.setSubLabel(menu, LANGUAGE_INDEX, Text.load(Locale.nameId()));
    }

    function activityLabels() as Array<String> {
        var labels = [] as Array<String>;
        for (var activity = 0; activity < Activities.COUNT; activity++) {
            labels.add(Activities.label(activity));
        }

        return labels;
    }

    function languageNames() as Array<String> {
        return [Text.load(Rez.Strings.LanguageEnglish), Text.load(Rez.Strings.LanguagePortuguese)] as Array<String>;
    }
}

class SettingsDelegate extends WatchUi.Menu2InputDelegate {
    private var menu as WatchUi.Menu2;
    private var listMenu as WatchUi.Menu2;

    function initialize(settingsMenu as WatchUi.Menu2, routeListMenu as WatchUi.Menu2) {
        Menu2InputDelegate.initialize();
        menu = settingsMenu;
        listMenu = routeListMenu;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        if (item.getId() == :activity) {
            ChoiceMenu.open(
                Text.load(Rez.Strings.ActivityLabel),
                SettingsMenu.activityLabels(),
                Activities.current,
                method(:onActivity)
            );
        } else if (item.getId() == :language) {
            ChoiceMenu.open(
                Text.load(Rez.Strings.LanguageLabel),
                SettingsMenu.languageNames(),
                Locale.current,
                method(:onLanguage)
            );
        }
    }

    function onActivity(choice as Number) as Void {
        Log.write("settings", "activity=" + choice);
        Activities.change(choice);
        refresh();
    }

    function onLanguage(choice as Number) as Void {
        Log.write("settings", "language=" + choice);
        Locale.change(choice);
        refresh();
    }

    private function refresh() as Void {
        SettingsMenu.relabel(menu);
        RouteListMenu.relabel(listMenu);
        WatchUi.requestUpdate();
    }
}

// Lista de opções para escolher uma: a atual vem marcada e já em foco. Escolher aplica e volta. Cada linha é desenhada
// à mão para o anel e o nome ficarem colados, sempre em preto e branco.
module ChoiceMenu {
    const FONT = Graphics.FONT_MEDIUM;
    const ITEM_HEIGHT = 56;

    function open(title as String, labels as Array<String>, selected as Number, onChosen as Method) as Void {
        var menu = new WatchUi.CustomMenu(ITEM_HEIGHT, Graphics.COLOR_WHITE, {
            :title => new ChoiceTitle(title),
            :focus => selected,
        });
        for (var index = 0; index < labels.size(); index++) {
            menu.addItem(new ChoiceItem(index, labels[index], index == selected));
        }

        WatchUi.pushView(menu, new ChoiceDelegate(onChosen), WatchUi.SLIDE_LEFT);
    }
}

class ChoiceTitle extends WatchUi.Drawable {
    private var text as String;

    function initialize(title as String) {
        Drawable.initialize({});
        text = title;
    }

    function draw(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        dc.drawText(
            dc.getWidth() / 2,
            dc.getHeight() / 2,
            ChoiceMenu.FONT,
            text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }
}

// Anel vazio, ou com o miolo cheio na opção escolhida, e o nome logo à direita. O conjunto fica centrado na linha. A
// linha em foco leva uma linha preta em cima e outra embaixo, como nos menus do sistema.
class ChoiceItem extends WatchUi.CustomMenuItem {
    const RING_RADIUS = 11;
    const RING_WIDTH = 3;
    const DOT_GAP = 4;
    const RING_TEXT_GAP = 4;
    const FOCUS_LINE_WIDTH = 2;

    private var label as String;
    private var chosen as Boolean;

    function initialize(identifier as Number, text as String, isChosen as Boolean) {
        CustomMenuItem.initialize(identifier, {});
        label = text;
        chosen = isChosen;
    }

    function draw(dc as Graphics.Dc) as Void {
        var ringDiameter = RING_RADIUS * 2;
        var groupWidth = ringDiameter + RING_TEXT_GAP + dc.getTextWidthInPixels(label, ChoiceMenu.FONT);
        var left = (dc.getWidth() - groupWidth) / 2;
        var centerX = left + RING_RADIUS;
        var centerY = dc.getHeight() / 2;

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        if (isFocused()) {
            dc.setPenWidth(FOCUS_LINE_WIDTH);
            dc.drawLine(0, 0, dc.getWidth(), 0);
            dc.drawLine(0, dc.getHeight() - 1, dc.getWidth(), dc.getHeight() - 1);
        }

        dc.setPenWidth(RING_WIDTH);
        dc.drawCircle(centerX, centerY, RING_RADIUS);

        if (chosen) {
            dc.fillCircle(centerX, centerY, RING_RADIUS - DOT_GAP);
        }

        dc.drawText(
            left + ringDiameter + RING_TEXT_GAP,
            centerY,
            ChoiceMenu.FONT,
            label,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }
}

class ChoiceDelegate extends WatchUi.Menu2InputDelegate {
    private var onChosen as Method;

    function initialize(callback as Method) {
        Menu2InputDelegate.initialize();
        onChosen = callback;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        onChosen.invoke(item.getId() as Number);
    }
}
