import Toybox.Graphics;
import Toybox.Lang;

// Desenha a seta de cada manobra. As coordenadas em pixels são calculadas uma vez, na criação.
class ArrowPainter {
    const PEN_FRACTION = 0.2f;

    private var paths as Array<Array<Number> >;
    private var heads as Array<Array<Array<Number> > >;
    private var penWidth as Number;

    // scale é a metade do lado da caixa da seta, em pixels.
    function initialize(centerX as Number, centerY as Number, scale as Number) {
        penWidth = (scale * PEN_FRACTION).toNumber();
        paths = new Array<Array<Number> >[ManeuverKind.ARRIVE + 1];
        heads = new Array<Array<Array<Number> > >[ManeuverKind.ARRIVE + 1];

        for (var kind = ManeuverKind.SLIGHT_LEFT; kind <= ManeuverKind.ARRIVE; kind++) {
            var shape = ArrowShapes.of(kind);
            paths[kind] = pixels(shape.path, centerX, centerY, scale);
            var corners = pixels(shape.head, centerX, centerY, scale);
            heads[kind] = [
                [corners[0], corners[1]],
                [corners[2], corners[3]],
                [corners[4], corners[5]],
            ];
        }
    }

    function draw(dc as Graphics.Dc, kind as Number) as Void {
        var path = paths[kind];
        dc.setPenWidth(penWidth);

        for (var index = 2; index < path.size(); index += 2) {
            dc.drawLine(path[index - 2], path[index - 1], path[index], path[index + 1]);
            if (index + 2 < path.size()) {
                dc.fillCircle(path[index], path[index + 1], penWidth / 2);
            }
        }

        dc.fillPolygon(heads[kind] as Array<[Numeric, Numeric]>);
    }

    private function pixels(
        units as Array<Float>,
        centerX as Number,
        centerY as Number,
        scale as Number
    ) as Array<Number> {
        var result = new Array<Number>[units.size()];
        for (var index = 0; index < units.size(); index += 2) {
            result[index] = centerX + (units[index] * scale).toNumber();
            result[index + 1] = centerY + (units[index + 1] * scale).toNumber();
        }

        return result;
    }
}
