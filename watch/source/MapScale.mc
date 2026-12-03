import Toybox.Lang;

// A escala do mapa é o comprimento, em metros, de uma barra de BAR_PIXELS na tela. A escala sobe sozinha quando a rota
// mais próxima sairia da tela e só desce com folga, para não ficar trocando perto do limite.
module MapScale {
    const BAR_METERS = [200, 500, 1000, 2000, 5000, 10000, 20000, 50000, 100000] as Array<Number>;
    const BAR_PIXELS = 46;
    // A rota mais próxima cabe quando está a até 1,6 barra (80% do raio visível, que é de duas barras).
    const FIT_NUMERATOR = 8;
    const FIT_DENOMINATOR = 5;
    // Desce de escala só quando a rota está a menos de 1,25 barra da escala menor.
    const RELEASE_NUMERATOR = 5;
    const RELEASE_DENOMINATOR = 4;

    function choose(current as Number, distanceMeters as Number) as Number {
        var index = current;
        var last = BAR_METERS.size() - 1;

        while (index < last && distanceMeters * FIT_DENOMINATOR > BAR_METERS[index] * FIT_NUMERATOR) {
            index++;
        }

        while (index > 0 && distanceMeters * RELEASE_DENOMINATOR <= BAR_METERS[index - 1] * RELEASE_NUMERATOR) {
            index--;
        }

        return index;
    }

    function pixelsPerMeter(index as Number) as Float {
        return BAR_PIXELS.toFloat() / BAR_METERS[index];
    }
}
