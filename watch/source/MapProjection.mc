import Toybox.Lang;

// Leva um ponto da grade local (metros, x leste, y norte) para a tela do mapa. O ciclista fica no centro e o rumo
// aponta para cima. Sem rumo, o norte aponta para cima.
class MapProjection {
    public var pixelsPerMeter as Float = 1.0f;

    private var originX as Float = 0.0f;
    private var originY as Float = 0.0f;
    private var headingEast as Float = 0.0f;
    private var headingNorth as Float = 1.0f;

    function set(userX as Float, userY as Float, east as Float, north as Float, scale as Float) as Void {
        originX = userX;
        originY = userY;
        headingEast = east;
        headingNorth = north;
        pixelsPerMeter = scale;
    }

    // Metros à direita do rumo: o leste vira direita quando o rumo é norte.
    function screenX(x as Float, y as Float) as Float {
        var right = (x - originX) * headingNorth - (y - originY) * headingEast;
        return MapLayout.CENTER_X + right * pixelsPerMeter;
    }

    function screenY(x as Float, y as Float) as Float {
        var forward = (x - originX) * headingEast + (y - originY) * headingNorth;
        return MapLayout.CENTER_Y - forward * pixelsPerMeter;
    }
}
