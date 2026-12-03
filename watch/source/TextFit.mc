import Toybox.Graphics;
import Toybox.Lang;

module TextFit {
    // Tira letras do fim até o texto caber em maxWidth pixels. Chamada só quando o texto muda, nunca a cada quadro.
    function fit(dc as Graphics.Dc, text as String, font as Graphics.FontType, maxWidth as Number) as String {
        var result = text;

        while (result.length() > 1 && dc.getTextWidthInPixels(result, font) > maxWidth) {
            result = result.substring(0, result.length() - 1) as String;
        }

        return result;
    }
}
