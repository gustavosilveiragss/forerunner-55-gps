import Toybox.Attention;
import Toybox.Lang;
import Toybox.Timer;
import Toybox.WatchUi;

const ATTENTION_PULSE_MS = 150;
const ATTENTION_PAUSE_MS = 100;
const ATTENTION_LONG_MS = 500;
const ATTENTION_LIGHT_MS = 3000;
const ATTENTION_PULSE_COUNTS = ({ :pulse1 => 1, :pulse2 => 2, :pulse3 => 3 }) as Dictionary<Symbol, Number>;

module AttentionMenu {
    function build() as WatchUi.Menu2 {
        var menu = new WatchUi.Menu2({ :title => "Vibração e luz" });
        menu.addItem(new WatchUi.MenuItem("1 pulso 150ms", null, :pulse1, null));
        menu.addItem(new WatchUi.MenuItem("2 pulsos", null, :pulse2, null));
        menu.addItem(new WatchUi.MenuItem("3 pulsos", null, :pulse3, null));
        menu.addItem(new WatchUi.MenuItem("1 longo 500ms", null, :long, null));
        menu.addItem(new WatchUi.MenuItem("Luz 3s", null, :light, null));
        menu.addItem(new WatchUi.MenuItem("Bipe", null, :tone, null));
        return menu;
    }

    function vibrate(pulses as Number, pulseMs as Number) as Void {
        if (!(Attention has :vibrate)) {
            return;
        }

        var profiles = [] as Array<Attention.VibeProfile>;
        for (var i = 0; i < pulses; i++) {
            profiles.add(new Attention.VibeProfile(100, pulseMs));
            if (i < pulses - 1) {
                profiles.add(new Attention.VibeProfile(0, ATTENTION_PAUSE_MS));
            }
        }

        Attention.vibrate(profiles);
    }
}

class AttentionDelegate extends WatchUi.Menu2InputDelegate {
    private var lightTimer as Timer.Timer = new Timer.Timer();

    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        var pulses = ATTENTION_PULSE_COUNTS[id as Symbol];
        if (pulses != null) {
            AttentionMenu.vibrate(pulses, ATTENTION_PULSE_MS);
            return;
        }

        if (id == :long) {
            AttentionMenu.vibrate(1, ATTENTION_LONG_MS);
            return;
        }

        if (id == :light) {
            lightOn();
            return;
        }

        if (Attention has :playTone) {
            Attention.playTone(Attention.TONE_ALERT_HI);
        }
    }

    function lightOff() as Void {
        if (Attention has :backlight) {
            Attention.backlight(false);
        }
    }

    private function lightOn() as Void {
        if (Attention has :backlight) {
            Attention.backlight(true);
            lightTimer.start(method(:lightOff), ATTENTION_LIGHT_MS, false);
        }
    }
}
