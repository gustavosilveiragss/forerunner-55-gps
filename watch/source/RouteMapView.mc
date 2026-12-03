import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

// Tela do DOWN: a rota como linha, sem mapa de ruas, girada para o rumo do ciclista. Mostra de onde a rota está quando
// ele sai dela, com a linha de volta ao ponto mais próximo. Funciona até com a rota a quilômetros: a escala sobe
// sozinha. Volta com DOWN, UP ou BACK. START pausa e retoma como na tela da pedalada.
module RouteMap {
    function open(ride as Ride) as Void {
        WatchUi.pushView(new RouteMapView(ride), new RouteMapDelegate(ride), WatchUi.SLIDE_IMMEDIATE);
    }
}

class RouteMapView extends WatchUi.View {
    private var ride as Ride;
    private var track as Track;
    private var projection as MapProjection = new MapProjection();
    private var clip as LineClip = new LineClip();
    private var marker as Array<Array<Number> >;
    private var scaleIndex as Number = 0;
    private var scaleText as String = "";
    private var scaleTextIndex as Number = -1;
    private var farText as String = "";
    private var farRounded as Number = -1;

    function initialize(current as Ride) {
        View.initialize();
        ride = current;
        track = current.guidance.track;
        marker = [
            [MapLayout.CENTER_X, MapLayout.CENTER_Y - 10],
            [MapLayout.CENTER_X + 7, MapLayout.CENTER_Y + 8],
            [MapLayout.CENTER_X, MapLayout.CENTER_Y + 4],
            [MapLayout.CENTER_X - 7, MapLayout.CENTER_Y + 8],
        ];
    }

    function onShow() as Void {
        ride.showMap();
    }

    function onHide() as Void {
        ride.hideMap();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var guidance = ride.guidance;
        var progress = guidance.progress;
        var isOutside = progress.isOffLine || progress.offRoute;
        var useLocator = isOutside && ride.locator.hasResult;
        var nearestAlong = useLocator ? ride.locator.along : progress.along;
        var nearestX = track.xAt(nearestAlong);
        var nearestY = track.yAt(nearestAlong);
        var returnMeters = distanceBetween(guidance.localX, guidance.localY, nearestX, nearestY);

        scaleIndex = MapScale.choose(scaleIndex, returnMeters.toNumber());
        var east = ride.heading.hasHeading ? ride.heading.east : 0.0f;
        var north = ride.heading.hasHeading ? ride.heading.north : 1.0f;
        projection.set(guidance.localX, guidance.localY, east, north, MapScale.pixelsPerMeter(scaleIndex));

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_WHITE);
        dc.clear();
        drawRoute(dc, nearestAlong, isOutside ? -1.0f : progress.along);
        drawReturn(dc, nearestX, nearestY, returnMeters);
        drawMarkers(dc, guidance);
        drawUser(dc);
        drawNorth(dc, east, north);
        drawTexts(dc, guidance, returnMeters);
    }

    private function distanceBetween(fromX as Float, fromY as Float, toX as Float, toY as Float) as Float {
        var offsetX = toX - fromX;
        var offsetY = toY - fromY;
        return Math.sqrt(offsetX * offsetX + offsetY * offsetY) as Float;
    }

    // Só os trechos perto de onde o ciclista está na rota: o resto sairia da tela e custaria desenho à toa.
    private function drawRoute(dc as Graphics.Dc, centerAlong as Float, doneAlong as Float) as Void {
        var reach = MapScale.BAR_METERS[scaleIndex] * MapLayout.WINDOW_REACH_BARS;
        var center = track.segmentAt(centerAlong);
        var first = center;
        var last = center;

        while (
            first > 0 &&
            center - first < MapLayout.MAX_SEGMENTS_EACH_SIDE &&
            centerAlong - track.distances[first] < reach
        ) {
            first--;
        }

        while (
            last < track.pointCount - 2 &&
            last - center < MapLayout.MAX_SEGMENTS_EACH_SIDE &&
            track.distances[last + 1] - centerAlong < reach
        ) {
            last++;
        }

        for (var index = first; index <= last; index++) {
            drawSegment(dc, index, track.distances[index + 1] <= doneAlong);
        }
    }

    private function drawSegment(dc as Graphics.Dc, index as Number, isDone as Boolean) as Void {
        var fromX = projection.screenX(track.pointsX[index], track.pointsY[index]);
        var fromY = projection.screenY(track.pointsX[index], track.pointsY[index]);
        var toX = projection.screenX(track.pointsX[index + 1], track.pointsY[index + 1]);
        var toY = projection.screenY(track.pointsX[index + 1], track.pointsY[index + 1]);
        if (!clip.clip(fromX, fromY, toX, toY)) {
            return;
        }

        var pen = isDone ? MapLayout.DONE_PEN : MapLayout.AHEAD_PEN;
        dc.setColor(isDone ? MapLayout.COLOR_DONE : MapLayout.COLOR_AHEAD, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(pen);
        dc.drawLine(clip.startX, clip.startY, clip.endX, clip.endY);

        if (clip.endsInside) {
            dc.fillCircle(clip.endX, clip.endY, pen / 2);
        }
    }

    // A linha vermelha liga o ciclista ao ponto da rota mais perto dele.
    private function drawReturn(dc as Graphics.Dc, nearestX as Float, nearestY as Float, meters as Float) as Void {
        if (meters < MapLayout.RETURN_LINE_METERS) {
            return;
        }

        var toX = projection.screenX(nearestX, nearestY);
        var toY = projection.screenY(nearestX, nearestY);
        if (!clip.clip(MapLayout.CENTER_X.toFloat(), MapLayout.CENTER_Y.toFloat(), toX, toY)) {
            return;
        }

        dc.setColor(MapLayout.COLOR_RETURN, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(MapLayout.RETURN_PEN);
        dc.drawLine(clip.startX, clip.startY, clip.endX, clip.endY);

        if (clip.endsInside) {
            dc.fillCircle(clip.endX, clip.endY, MapLayout.MARKER_RADIUS);
        }
    }

    // Largada em verde, chegada em preta e a próxima manobra em magenta.
    private function drawMarkers(dc as Graphics.Dc, guidance as Guidance) as Void {
        drawDot(dc, 0, MapLayout.COLOR_START);
        drawDot(dc, track.pointCount - 1, MapLayout.COLOR_END);

        var count = track.maneuverPoints.size();
        if (guidance.state == GuidanceState.NAVIGATING && guidance.nextManeuver < count) {
            drawDot(dc, track.maneuverPoints[guidance.nextManeuver], MapLayout.COLOR_NEXT);
        }
    }

    private function drawDot(dc as Graphics.Dc, pointIndex as Number, color as Number) as Void {
        var screenX = projection.screenX(track.pointsX[pointIndex], track.pointsY[pointIndex]);
        var screenY = projection.screenY(track.pointsX[pointIndex], track.pointsY[pointIndex]);
        var isInside =
            screenX >= 0.0f && screenX <= MapLayout.SCREEN_SIZE && screenY >= 0.0f && screenY <= MapLayout.SCREEN_SIZE;
        if (!isInside) {
            return;
        }

        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(screenX, screenY, MapLayout.MARKER_RADIUS);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        dc.drawCircle(screenX, screenY, MapLayout.MARKER_RADIUS);
    }

    // Com rumo, uma seta aponta para cima. Sem rumo, um círculo: não há para onde apontar.
    private function drawUser(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        if (ride.heading.hasHeading) {
            dc.fillPolygon(marker as Array<[Numeric, Numeric]>);
        } else {
            dc.fillCircle(MapLayout.CENTER_X, MapLayout.CENTER_Y, MapLayout.MARKER_RADIUS + 1);
        }
    }

    // O N gira na borda e mostra onde fica o norte.
    private function drawNorth(dc as Graphics.Dc, east as Float, north as Float) as Void {
        var halfScreen = MapLayout.SCREEN_SIZE / 2;
        var northX = halfScreen - east * MapLayout.NORTH_RING;
        var northY = halfScreen - north * MapLayout.NORTH_RING;

        dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            northX,
            northY,
            MapLayout.TEXT_FONT,
            Text.load(Rez.Strings.MapNorth),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }

    private function drawTexts(dc as Graphics.Dc, guidance as Guidance, returnMeters as Float) as Void {
        if (guidance.state == GuidanceState.NO_GPS) {
            drawLabel(dc, MapLayout.TOP_TEXT_Y, Text.load(Rez.Strings.RideNoGps), Graphics.COLOR_RED);
        } else if (returnMeters >= MapLayout.RETURN_LINE_METERS) {
            drawLabel(dc, MapLayout.TOP_TEXT_Y, farLabel(returnMeters), Graphics.COLOR_RED);
        }

        drawScale(dc);
    }

    // A barra de escala e o valor dela, sobre um fundo branco para a rota não riscar o texto.
    private function drawScale(dc as Graphics.Dc) as Void {
        var halfScreen = MapLayout.SCREEN_SIZE / 2;
        var left = halfScreen - MapScale.BAR_PIXELS / 2;
        var right = halfScreen + MapScale.BAR_PIXELS / 2;

        drawLabel(dc, MapLayout.BAR_LABEL_Y, barLabel(), Graphics.COLOR_BLACK);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(left, MapLayout.BAR_Y - MapLayout.BAR_TICK, MapScale.BAR_PIXELS + 1, MapLayout.BAR_TICK + 1);

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        dc.drawLine(left, MapLayout.BAR_Y, right, MapLayout.BAR_Y);
        dc.drawLine(left, MapLayout.BAR_Y - MapLayout.BAR_TICK, left, MapLayout.BAR_Y);
        dc.drawLine(right, MapLayout.BAR_Y - MapLayout.BAR_TICK, right, MapLayout.BAR_Y);
    }

    private function drawLabel(dc as Graphics.Dc, centerY as Number, text as String, color as Number) as Void {
        var halfScreen = MapLayout.SCREEN_SIZE / 2;
        var size = dc.getTextDimensions(text, MapLayout.TEXT_FONT);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(halfScreen - size[0] / 2 - 2, centerY - size[1] / 2, size[0] + 4, size[1]);

        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            halfScreen,
            centerY,
            MapLayout.TEXT_FONT,
            text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }

    // O texto só é refeito quando o número mostrado muda.
    private function farLabel(meters as Float) as String {
        var rounded = Distance.rounded(meters.toNumber());
        if (rounded != farRounded) {
            farRounded = rounded;
            farText = Text.load(Rez.Strings.MapFar) + " " + Distance.format(rounded);
        }

        return farText;
    }

    private function barLabel() as String {
        if (scaleTextIndex != scaleIndex) {
            scaleTextIndex = scaleIndex;
            scaleText = Distance.format(MapScale.BAR_METERS[scaleIndex]);
        }

        return scaleText;
    }
}

class RouteMapDelegate extends WatchUi.BehaviorDelegate {
    private var ride as Ride;

    function initialize(current as Ride) {
        BehaviorDelegate.initialize();
        ride = current;
    }

    function onSelect() as Boolean {
        ride.togglePause();
        return true;
    }

    function onNextPage() as Boolean {
        return close();
    }

    function onPreviousPage() as Boolean {
        return close();
    }

    function onBack() as Boolean {
        return close();
    }

    private function close() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        return true;
    }
}
