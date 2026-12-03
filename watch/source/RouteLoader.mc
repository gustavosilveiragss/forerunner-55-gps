import Toybox.Lang;
import Toybox.StringUtil;

// Prepara a rota guardada numa vaga para a decodificação. Devolve null se a vaga está vazia ou a rota não é confiável.
module RouteLoader {
    function begin(slot as Number) as TrackBuilder? {
        var encoded = RouteStore.encoded(slot);
        if (encoded == null) {
            Log.write("loader", "vaga " + slot + " vazia");
            return null;
        }

        var builder = fromEncoded(encoded);
        Log.write("loader", "vaga " + slot + " chars=" + encoded.length() + " valida=" + (builder == null ? 0 : 1));
        return builder;
    }

    function fromEncoded(encoded as String) as TrackBuilder? {
        var options = {
            :fromRepresentation => StringUtil.REPRESENTATION_STRING_BASE64,
            :toRepresentation => StringUtil.REPRESENTATION_BYTE_ARRAY,
        };

        try {
            var reader = new ByteReader(StringUtil.convertEncodedString(encoded, options) as ByteArray);
            return RouteFormat.isValid(reader) ? new TrackBuilder(reader) : null;
        } catch (exception) {
            Log.write("error", "loader " + exception.getErrorMessage());
            return null;
        }
    }
}
