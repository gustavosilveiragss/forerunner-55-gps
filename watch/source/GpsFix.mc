import Toybox.Lang;
import Toybox.Math;

// Última posição usável do GPS. O rumo é um vetor unitário (leste, norte), zerado quando o relógio está parado ou
// devagar demais para o rumo valer.
class GpsFix {
    public var latMicrodegrees as Number = 0;
    public var lonMicrodegrees as Number = 0;
    public var headingEast as Float = 0.0f;
    public var headingNorth as Float = 0.0f;
    public var speed as Float = 0.0f;
    public var minHeadingSpeed as Float = 1.5f;

    // radians é o rumo do GPS, com 0 ao norte e crescendo no sentido horário. MetersPerSecond é a velocidade.
    function setHeading(radians as Float?, metersPerSecond as Float?) as Void {
        headingEast = 0.0f;
        headingNorth = 0.0f;
        speed = metersPerSecond == null ? 0.0f : metersPerSecond;

        if (radians == null || speed < minHeadingSpeed) {
            return;
        }

        headingEast = Math.sin(radians) as Float;
        headingNorth = Math.cos(radians) as Float;
    }
}
