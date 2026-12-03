import Toybox.Communications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

const CODE_FIELD = "code";

// Pede ao servidor um código de seis símbolos e o mostra. O site troca esse código por uma sessão no navegador.
module PairingScreen {
    function open() as Void {
        var view = new PairingView();
        WatchUi.pushView(view, new PairingDelegate(), WatchUi.SLIDE_LEFT);
        ServerApi.request("/api/pair/code", Communications.HTTP_REQUEST_METHOD_POST, view.method(:onResponse));
    }
}

class PairingView extends WatchUi.View {
    private var hint as String = Text.load(Rez.Strings.PairingRequesting);
    private var code as String = "";

    function initialize() {
        View.initialize();
    }

    function onResponse(responseCode as Number, data as Dictionary or String or Null) as Void {
        var issued = data instanceof Dictionary ? data[CODE_FIELD] : null;
        if (responseCode == 200 && issued instanceof String && issued.length() > 0) {
            code = PairingText.spaced(issued);
            hint = Text.load(Rez.Strings.PairingHint);
        } else {
            code = "";
            hint = SyncText.failure(responseCode);
        }

        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var centered = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var centerX = dc.getWidth() / 2;
        var centerY = dc.getHeight() / 2;

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_WHITE);
        dc.clear();
        dc.drawText(centerX, centerY / 2, Graphics.FONT_XTINY, hint, centered);
        dc.drawText(centerX, centerY, Graphics.FONT_LARGE, code, centered);
    }
}

class PairingDelegate extends WatchUi.BehaviorDelegate {
    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onBack() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}
