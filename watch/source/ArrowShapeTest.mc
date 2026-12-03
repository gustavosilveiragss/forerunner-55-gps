import Toybox.Lang;
import Toybox.Test;

(:test)
module ArrowAsserts {
    function isInsideTheUnitBox(values as Array<Float>) as Boolean {
        for (var index = 0; index < values.size(); index++) {
            if (values[index] < -1.0f || values[index] > 1.0f) {
                return false;
            }
        }

        return true;
    }

    // A ponta é a mesma de cada lado da seta, e as duas pontas da base trocam de lugar no espelho.
    function isMirror(left as ArrowShape, right as ArrowShape) as Boolean {
        return (
            mirrors(left.path, right.path, 4, 4) &&
            mirrors(left.head, right.head, 0, 0) &&
            mirrors(left.head, right.head, 2, 4) &&
            mirrors(left.head, right.head, 4, 2)
        );
    }

    function mirrors(
        left as Array<Float>,
        right as Array<Float>,
        leftPoint as Number,
        rightPoint as Number
    ) as Boolean {
        return (
            TestMath.isNear(left[leftPoint], -right[rightPoint], 0.001) &&
            TestMath.isNear(left[leftPoint + 1], right[rightPoint + 1], 0.001)
        );
    }
}

(:test)
function everyShapeFitsInTheUnitBox(logger as Test.Logger) as Boolean {
    for (var kind = ManeuverKind.SLIGHT_LEFT; kind <= ManeuverKind.ARRIVE; kind++) {
        var shape = ArrowShapes.of(kind);
        var fits = ArrowAsserts.isInsideTheUnitBox(shape.path) && ArrowAsserts.isInsideTheUnitBox(shape.head);

        if (!fits || shape.head.size() != 6) {
            return false;
        }
    }

    return true;
}

(:test)
function rightTurnsMirrorLeftTurns(logger as Test.Logger) as Boolean {
    var offset = ManeuverKind.SLIGHT_RIGHT - ManeuverKind.SLIGHT_LEFT;

    for (var kind = ManeuverKind.SLIGHT_LEFT; kind <= ManeuverKind.SHARP_LEFT; kind++) {
        var left = ArrowShapes.of(kind);
        var right = ArrowShapes.of(kind + offset);

        if (!ArrowAsserts.isMirror(left, right)) {
            return false;
        }
    }

    return true;
}

(:test)
function aNormalTurnEndsPerpendicularToTheShaft(logger as Test.Logger) as Boolean {
    var left = ArrowShapes.of(ManeuverKind.LEFT);
    var right = ArrowShapes.of(ManeuverKind.RIGHT);

    return (
        TestMath.isNear(left.path[5], left.path[3], 0.001) &&
        left.path[4] < 0.0f &&
        TestMath.isNear(right.path[5], right.path[3], 0.001) &&
        right.path[4] > 0.0f
    );
}

(:test)
function slightTurnsPointUpAndSharpTurnsPointDown(logger as Test.Logger) as Boolean {
    var slight = ArrowShapes.of(ManeuverKind.SLIGHT_LEFT);
    var sharp = ArrowShapes.of(ManeuverKind.SHARP_LEFT);

    return slight.path[5] < slight.path[3] && sharp.path[5] > sharp.path[3];
}
