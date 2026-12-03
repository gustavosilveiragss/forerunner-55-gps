import Toybox.Lang;

// Lê números little-endian de um ByteArray. Reusa o dicionário de opções para não alocar a cada leitura.
class ByteReader {
    private var bytes as ByteArray;
    private var options as { :offset as Number, :endianness as Lang.Endian };

    function initialize(source as ByteArray) {
        bytes = source;
        options = { :offset => 0, :endianness => Lang.ENDIAN_LITTLE };
    }

    function size() as Number {
        return bytes.size();
    }

    function uint8(offset as Number) as Number {
        return read(Lang.NUMBER_FORMAT_UINT8, offset);
    }

    function uint16(offset as Number) as Number {
        return read(Lang.NUMBER_FORMAT_UINT16, offset);
    }

    function int16(offset as Number) as Number {
        return read(Lang.NUMBER_FORMAT_SINT16, offset);
    }

    function int32(offset as Number) as Number {
        return read(Lang.NUMBER_FORMAT_SINT32, offset);
    }

    private function read(format as Lang.NumberFormat, offset as Number) as Number {
        options[:offset] = offset;
        return bytes.decodeNumber(format, options) as Number;
    }
}
