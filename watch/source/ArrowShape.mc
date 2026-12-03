import Toybox.Lang;
import Toybox.Math;

// Forma de uma seta em unidades de -1 a 1 (x para a direita, y para baixo). path é a linha, de dois em dois
// números (x, y), e head é o triângulo da ponta: ponta e as duas pontas da base.
class ArrowShape {
    public var path as Array<Float>;
    public var head as Array<Float>;

    function initialize(linePoints as Array<Float>, headPoints as Array<Float>) {
        path = linePoints;
        head = headPoints;
    }
}

module ArrowShapes {
    const SHAFT_START_Y = 0.9f;
    const BEND_Y = 0.2f;
    const BRANCH_LENGTH = 0.55f;
    const HEAD_LENGTH = 0.35f;
    const HEAD_HALF_WIDTH = 0.3f;
    const RADIANS_PER_DEGREE = 0.017453292f;
    const DEGREES_PER_STEP = 45;
    const U_TURN_SIDE = 0.45f;
    const U_TURN_TOP = -0.35f;
    const U_TURN_END_Y = 0.3f;
    const FLAG_POLE_X = -0.35f;

    function of(kind as Number) as ArrowShape {
        if (kind == ManeuverKind.U_TURN) {
            return uTurn();
        }

        if (kind == ManeuverKind.ARRIVE) {
            return flag();
        }

        // As curvas à esquerda vêm antes das à direita, cada lado de leve a forte: 45, 90 e 135 graus.
        var isRight = kind >= ManeuverKind.SLIGHT_RIGHT;
        var step = kind - (isRight ? ManeuverKind.SLIGHT_RIGHT : ManeuverKind.SLIGHT_LEFT);
        return turn((step + 1) * DEGREES_PER_STEP, isRight);
    }

    // Haste até a dobra e, dali, um ramo na direção da curva. A ponta segue a direção do ramo.
    function turn(degrees as Number, isRight as Boolean) as ArrowShape {
        var radians = degrees * RADIANS_PER_DEGREE;
        var directionX = (isRight ? 1.0f : -1.0f) * (Math.sin(radians) as Float);
        var directionY = -(Math.cos(radians) as Float);
        var endX = directionX * BRANCH_LENGTH;
        var endY = BEND_Y + directionY * BRANCH_LENGTH;

        return new ArrowShape(
            [0.0f, SHAFT_START_Y, 0.0f, BEND_Y, endX, endY] as Array<Float>,
            head(endX, endY, directionX, directionY)
        );
    }

    // Sobe, cruza para a esquerda e desce.
    function uTurn() as ArrowShape {
        var path =
            [
                U_TURN_SIDE,
                SHAFT_START_Y,
                U_TURN_SIDE,
                U_TURN_TOP,
                -U_TURN_SIDE,
                U_TURN_TOP,
                -U_TURN_SIDE,
                U_TURN_END_Y,
            ] as Array<Float>;

        return new ArrowShape(path, head(-U_TURN_SIDE, U_TURN_END_Y, 0.0f, 1.0f));
    }

    function flag() as ArrowShape {
        var pole = [FLAG_POLE_X, SHAFT_START_Y, FLAG_POLE_X, -SHAFT_START_Y] as Array<Float>;
        var cloth = [0.65f, -0.5f, FLAG_POLE_X, -SHAFT_START_Y, FLAG_POLE_X, -0.1f] as Array<Float>;

        return new ArrowShape(pole, cloth);
    }

    function head(endX as Float, endY as Float, directionX as Float, directionY as Float) as Array<Float> {
        return (
            [
                endX + directionX * HEAD_LENGTH,
                endY + directionY * HEAD_LENGTH,
                endX - directionY * HEAD_HALF_WIDTH,
                endY + directionX * HEAD_HALF_WIDTH,
                endX + directionY * HEAD_HALF_WIDTH,
                endY - directionX * HEAD_HALF_WIDTH,
            ] as Array<Float>
        );
    }
}
