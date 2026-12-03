import Toybox.Lang;
import Toybox.WatchUi;

// Textos do relógio vêm de resources/strings, na língua de Locale. Nesses textos $1$ e $2$ são os números de format.
// Cada texto é resolvido uma vez por idioma: as telas redesenham várias vezes por segundo e não refazem a busca.
module Text {
    var cache as Dictionary<ResourceId, String> = ({}) as Dictionary<ResourceId, String>;
    var cacheLanguage as Number = Locale.ENGLISH;

    function load(id as ResourceId) as String {
        if (cacheLanguage != Locale.current) {
            cache = ({}) as Dictionary<ResourceId, String>;
            cacheLanguage = Locale.current;
        }

        var cached = cache[id];
        if (cached != null) {
            return cached;
        }

        var text = Locale.pick(WatchUi.loadResource(id) as String);
        cache[id] = text;
        return text;
    }

    function format(id as ResourceId, arguments as Array<Number>) as String {
        return Lang.format(load(id), arguments as Array);
    }
}
