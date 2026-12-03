import Toybox.Lang;

// Fila circular das últimas linhas de log. Quando enche, a linha mais antiga some e dropped conta quantas sumiram.
// take separa as linhas mais antigas para um envio sem tirá-las: só confirm as remove, e linhas que a fila descartar
// durante o envio deixam de contar como separadas.
class LogBuffer {
    const CAPACITY = 60;

    public var dropped as Number = 0;

    private var lines as Array<String?> = new Array<String?>[CAPACITY];
    private var first as Number = 0;
    private var stored as Number = 0;
    private var reserved as Number = 0;

    function size() as Number {
        return stored;
    }

    function add(line as String) as Void {
        if (stored == CAPACITY) {
            first = (first + 1) % CAPACITY;
            stored--;
            dropped++;
            reserved = reserved > 0 ? reserved - 1 : 0;
        }

        lines[(first + stored) % CAPACITY] = line;
        stored++;
    }

    // As linhas mais antigas que cabem em maxChars. A primeira vai sempre, mesmo sozinha acima do limite.
    function take(maxChars as Number) as Array<String> {
        var taken = [] as Array<String>;
        var chars = 0;
        reserved = 0;

        while (reserved < stored) {
            var line = lines[(first + reserved) % CAPACITY] as String;
            chars += line.length() + 1;

            if (reserved > 0 && chars > maxChars) {
                break;
            }

            taken.add(line);
            reserved++;
        }

        return taken;
    }

    // O envio deu certo: as linhas separadas por take saem da fila.
    function confirm() as Void {
        for (var index = 0; index < reserved; index++) {
            lines[(first + index) % CAPACITY] = null;
        }

        first = (first + reserved) % CAPACITY;
        stored -= reserved;
        reserved = 0;
    }

    // O envio falhou: as linhas separadas voltam a ser só da fila.
    function release() as Void {
        reserved = 0;
    }

    // As linhas mais novas que cabem em maxChars, na ordem em que foram escritas, sem tirá-las da fila.
    function newest(maxChars as Number) as Array<String> {
        var start = stored;
        var chars = 0;

        while (start > 0) {
            var line = lines[(first + start - 1) % CAPACITY] as String;
            chars += line.length() + 1;

            if (start < stored && chars > maxChars) {
                break;
            }

            start--;
        }

        var taken = [] as Array<String>;

        for (var index = start; index < stored; index++) {
            taken.add(lines[(first + index) % CAPACITY] as String);
        }

        return taken;
    }

    function takeDropped() as Number {
        var count = dropped;
        dropped = 0;
        return count;
    }
}
