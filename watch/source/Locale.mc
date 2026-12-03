import Toybox.Application;
import Toybox.Lang;

// Idioma do app, escolhido no menu Configurações e guardado no Storage. Cada texto de resources/strings traz as duas
// línguas como "inglês|português". Só o texto escolhido sai da barra, sem tabela de idiomas na memória.
module Locale {
    const ENGLISH = 0;
    const PORTUGUESE = 1;
    const COUNT = 2;
    const STORAGE_KEY = "language";
    const SEPARATOR = "|";

    var current as Number = ENGLISH;

    function load() as Void {
        var stored = Application.Storage.getValue(STORAGE_KEY);
        current = stored instanceof Number && stored == PORTUGUESE ? PORTUGUESE : ENGLISH;
    }

    function change(language as Number) as Void {
        current = language == PORTUGUESE ? PORTUGUESE : ENGLISH;

        // Sem espaço no Storage a escolha vale até fechar o app.
        try {
            Application.Storage.setValue(STORAGE_KEY, current);
        } catch (exception) {}
    }

    // Sem barra, o texto é o mesmo nas duas línguas.
    function pick(text as String) as String {
        var cut = text.find(SEPARATOR);
        if (cut == null) {
            return text;
        }

        var picked = current == ENGLISH ? text.substring(0, cut) : text.substring(cut + 1, null);
        return picked == null ? text : picked;
    }

    function decimalSeparator() as String {
        return current == PORTUGUESE ? "," : ".";
    }

    function nameId() as ResourceId {
        return current == PORTUGUESE ? Rez.Strings.LanguagePortuguese : Rez.Strings.LanguageEnglish;
    }
}
