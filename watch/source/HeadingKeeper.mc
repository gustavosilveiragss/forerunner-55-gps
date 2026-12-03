import Toybox.Lang;

// Guarda o último rumo do GPS que valeu. O FR55 não tem bússola: o rumo vem do deslocamento e some quando o relógio
// está parado, então a tela do mapa segue com a última direção em vez de girar sem motivo.
class HeadingKeeper {
    public var hasHeading as Boolean = false;
    public var east as Float = 0.0f;
    public var north as Float = 1.0f;

    function update(fix as GpsFix) as Void {
        var hasValue = fix.headingEast != 0.0f || fix.headingNorth != 0.0f;
        if (!hasValue) {
            return;
        }

        east = fix.headingEast;
        north = fix.headingNorth;
        hasHeading = true;
    }
}
