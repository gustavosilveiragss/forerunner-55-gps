import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;

(:test)
function textPicksTheHalfOfTheChosenLanguage(logger as Test.Logger) as Boolean {
    Locale.current = Locale.ENGLISH;
    var english = Locale.pick("Ready|Pronto").equals("Ready");
    Locale.current = Locale.PORTUGUESE;
    var portuguese = Locale.pick("Ready|Pronto").equals("Pronto");
    Locale.current = Locale.ENGLISH;

    return english && portuguese;
}

(:test)
function textWithoutASeparatorIsTheSameInBothLanguages(logger as Test.Logger) as Boolean {
    Locale.current = Locale.PORTUGUESE;
    var portuguese = Locale.pick("START").equals("START");
    Locale.current = Locale.ENGLISH;

    return portuguese && Locale.pick("START").equals("START");
}

(:test)
function everyStringHasBothLanguagesOrNone(logger as Test.Logger) as Boolean {
    Locale.current = Locale.ENGLISH;
    var english = Text.load(Rez.Strings.PrepareReady);
    Locale.current = Locale.PORTUGUESE;
    var portuguese = Text.load(Rez.Strings.PrepareReady);
    Locale.current = Locale.ENGLISH;

    return english.equals("Ready") && portuguese.equals("Pronto") && Text.load(Rez.Strings.AppName).equals("Bike GPS");
}

(:test)
function theLanguageIsEnglishUntilChosenAndIsKept(logger as Test.Logger) as Boolean {
    Application.Storage.deleteValue(Locale.STORAGE_KEY);
    Locale.current = Locale.PORTUGUESE;
    Locale.load();
    var byDefault = Locale.current == Locale.ENGLISH;

    Locale.change(Locale.PORTUGUESE);
    Locale.current = Locale.ENGLISH;
    Locale.load();
    var kept = Locale.current == Locale.PORTUGUESE;

    Application.Storage.setValue(Locale.STORAGE_KEY, 7);
    Locale.load();
    var unknown = Locale.current == Locale.ENGLISH;

    Application.Storage.deleteValue(Locale.STORAGE_KEY);
    Locale.current = Locale.ENGLISH;

    return byDefault && kept && unknown;
}

(:test)
function aCachedTextFollowsTheLanguageAndStaysTheSameInBetween(logger as Test.Logger) as Boolean {
    Locale.current = Locale.ENGLISH;
    var first = Text.load(Rez.Strings.RideArrivedHint);
    var again = Text.load(Rez.Strings.RideArrivedHint);
    Locale.current = Locale.PORTUGUESE;
    var portuguese = Text.load(Rez.Strings.RideArrivedHint);
    Locale.current = Locale.ENGLISH;

    return first.equals("START and BACK") && again.equals(first) && portuguese.equals("START e BACK");
}
