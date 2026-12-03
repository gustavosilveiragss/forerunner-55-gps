import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Tela de navegação: seta, distância e texto da ação. Pausa, fora da rota, chegada e GPS perdido trocam o conteúdo.
class RideView extends WatchUi.View {
    private var ride as Ride;
    private var painter as ArrowPainter? = null;
    private var actions as Array<String> = ActionText.all();
    private var shownStreet as String = "";
    private var fittedStreet as String = "";
    private var shownOffMeters as Number = -1;
    private var offText as String = "";

    function initialize(current as Ride) {
        View.initialize();
        ride = current;
    }

    function onLayout(dc as Graphics.Dc) as Void {
        painter = new ArrowPainter(dc.getWidth() / 2, RideLayout.ARROW_CENTER_Y, RideLayout.ARROW_SCALE);
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_WHITE);
        dc.clear();

        var guidance = ride.guidance;
        if (ride.clock.isPaused()) {
            drawMessage(dc, Rez.Strings.RidePaused, Text.load(Rez.Strings.RidePausedHint), Rez.Strings.RideBackHint);
            return;
        }

        if (guidance.state == GuidanceState.NAVIGATING) {
            drawGuidance(dc, guidance);
            return;
        }

        drawStatus(dc, guidance);
    }

    private function drawStatus(dc as Graphics.Dc, guidance as Guidance) as Void {
        if (guidance.state == GuidanceState.NO_GPS) {
            drawMessage(dc, Rez.Strings.RideNoGps, "", null);
            return;
        }

        if (guidance.state == GuidanceState.ARRIVED) {
            drawMessage(dc, Rez.Strings.RideArrived, "", Rez.Strings.RideArrivedHint);
            return;
        }

        drawMessage(dc, Rez.Strings.RideOffRoute, Distance.forDisplay(guidance.offMeters), null);
    }

    private function drawGuidance(dc as Graphics.Dc, guidance as Guidance) as Void {
        var centered = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var centerX = dc.getWidth() / 2;
        var arrow = painter;
        if (arrow != null) {
            arrow.draw(dc, guidance.kind);
        }

        dc.drawText(
            centerX,
            RideLayout.DISTANCE_Y,
            RideLayout.DISTANCE_FONT,
            Distance.forDisplay(guidance.meters),
            centered
        );
        dc.drawText(centerX, RideLayout.ACTION_Y, RideLayout.ACTION_FONT, actionLine(dc, guidance), centered);
    }

    // Um pouco fora da linha a rota segue valendo, e a linha de baixo diz o quanto: é o que importa para voltar.
    private function actionLine(dc as Graphics.Dc, guidance as Guidance) as String {
        if (guidance.offMeters > 0) {
            return offLine(guidance.offMeters);
        }

        var hasStreet = guidance.streetName.length() > 0;
        return hasStreet ? streetLine(dc, guidance.streetName) : actions[guidance.kind];
    }

    // O texto só é refeito quando a distância arredondada muda, para não alocar a cada quadro.
    private function offLine(meters as Number) as String {
        var rounded = Distance.rounded(meters);
        if (rounded != shownOffMeters) {
            shownOffMeters = rounded;
            offText = Text.load(Rez.Strings.RideOffNearby) + " " + Distance.format(rounded);
        }

        return offText;
    }

    // O ajuste à largura da tela só roda quando a curva muda, para não alocar a cada quadro.
    private function streetLine(dc as Graphics.Dc, street as String) as String {
        if (!street.equals(shownStreet)) {
            shownStreet = street;
            fittedStreet = TextFit.fit(dc, street, RideLayout.ACTION_FONT, RideLayout.STREET_MAX_WIDTH);
        }

        return fittedStreet;
    }

    private function drawMessage(
        dc as Graphics.Dc,
        title as ResourceId,
        subtitle as String,
        hint as ResourceId?
    ) as Void {
        var centered = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var centerX = dc.getWidth() / 2;

        dc.drawText(centerX, RideLayout.TITLE_Y, RideLayout.TITLE_FONT, Text.load(title), centered);
        dc.drawText(centerX, RideLayout.SUBTITLE_Y, RideLayout.SUBTITLE_FONT, subtitle, centered);

        if (hint != null) {
            dc.drawText(centerX, RideLayout.ACTION_Y, RideLayout.ACTION_FONT, Text.load(hint), centered);
        }
    }
}

class RideDelegate extends WatchUi.BehaviorDelegate {
    private var ride as Ride;

    function initialize(current as Ride) {
        BehaviorDelegate.initialize();
        ride = current;
    }

    function onSelect() as Boolean {
        ride.togglePause();
        return true;
    }

    function onPreviousPage() as Boolean {
        InfoPanel.open(ride);
        return true;
    }

    function onNextPage() as Boolean {
        RouteMap.open(ride);
        return true;
    }

    // Em marcha o BACK não faz nada, para um toque sem querer não encerrar a pedalada. Só pausado ele pergunta.
    function onBack() as Boolean {
        if (ride.clock.isPaused()) {
            EndRide.ask(ride);
        }

        return true;
    }
}
