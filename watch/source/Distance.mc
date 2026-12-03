import Toybox.Lang;

module Distance {
    const METERS_PER_KILOMETER = 1000;
    const METERS_PER_TENTH_KILOMETER = 100;
    const TENTHS_PER_KILOMETER = 10;
    const FINE_STEP_LIMIT_METERS = 100;
    const FINE_STEP_METERS = 5;
    const COARSE_STEP_METERS = 10;
    const WHOLE_KILOMETER_FROM_METERS = 10000;
    const HALF_KILOMETER_METERS = 500;

    function format(meters as Number) as String {
        if (meters < METERS_PER_KILOMETER) {
            return meters.toString() + " m";
        }

        var tenths = (meters + METERS_PER_TENTH_KILOMETER / 2) / METERS_PER_TENTH_KILOMETER;
        return (
            (tenths / TENTHS_PER_KILOMETER).toString() +
            Locale.decimalSeparator() +
            (tenths % TENTHS_PER_KILOMETER).toString() +
            " km"
        );
    }

    // Para células estreitas: a partir de 10 km os décimos saem e o número cabe.
    function formatShort(meters as Number) as String {
        if (meters < WHOLE_KILOMETER_FROM_METERS) {
            return format(meters);
        }

        return ((meters + HALF_KILOMETER_METERS) / METERS_PER_KILOMETER).toString() + " km";
    }

    // A tela não pisca a cada metro: de 5 em 5 abaixo de 100 m e de 10 em 10 acima.
    function rounded(meters as Number) as Number {
        var step = meters < FINE_STEP_LIMIT_METERS ? FINE_STEP_METERS : COARSE_STEP_METERS;
        return ((meters + step / 2) / step) * step;
    }

    function forDisplay(meters as Number) as String {
        return format(rounded(meters));
    }
}
