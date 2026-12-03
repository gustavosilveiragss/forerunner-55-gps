import Toybox.Lang;

// Recorta um segmento para a tela (Liang-Barsky), para o desenho nunca receber coordenadas absurdas de uma rota
// longa vista de perto. O resultado fica nos campos, sem alocar.
class LineClip {
    public var startX as Float = 0.0f;
    public var startY as Float = 0.0f;
    public var endX as Float = 0.0f;
    public var endY as Float = 0.0f;
    public var endsInside as Boolean = false;

    private var low as Float = 0.0f;
    private var high as Float = 1.0f;

    function clip(fromX as Float, fromY as Float, toX as Float, toY as Float) as Boolean {
        low = 0.0f;
        high = 1.0f;
        var spanX = toX - fromX;
        var spanY = toY - fromY;

        var visible =
            narrow(-spanX, fromX - MapLayout.CLIP_MIN) &&
            narrow(spanX, MapLayout.CLIP_MAX - fromX) &&
            narrow(-spanY, fromY - MapLayout.CLIP_MIN) &&
            narrow(spanY, MapLayout.CLIP_MAX - fromY);

        if (!visible) {
            return false;
        }

        startX = fromX + low * spanX;
        startY = fromY + low * spanY;
        endX = fromX + high * spanX;
        endY = fromY + high * spanY;
        endsInside = high >= 1.0f;

        return true;
    }

    // Uma borda do retângulo: encurta a faixa [low, high] do segmento que ainda fica dentro.
    private function narrow(direction as Float, distance as Float) as Boolean {
        if (direction == 0.0f) {
            return distance >= 0.0f;
        }

        var ratio = distance / direction;
        if (direction < 0.0f) {
            if (ratio > high) {
                return false;
            }

            low = ratio > low ? ratio : low;
        } else {
            if (ratio < low) {
                return false;
            }

            high = ratio < high ? ratio : high;
        }

        return true;
    }
}
