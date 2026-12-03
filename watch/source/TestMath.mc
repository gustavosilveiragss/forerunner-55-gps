import Toybox.Lang;

// Apoio dos testes. O módulo todo sai do build de release.
(:test)
module TestMath {
    const METERS_TOLERANCE = 1.5f;

    function isNear(actual as Numeric, expected as Numeric, tolerance as Numeric) as Boolean {
        return (actual - expected).abs() <= tolerance;
    }
}
