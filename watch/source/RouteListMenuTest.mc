import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;

(:test)
function theLowestFreeMemoryComesBackFromStorageAfterTheAppReopens(logger as Test.Logger) as Boolean {
    Locale.current = Locale.ENGLISH;
    RouteListMenu.rememberLowest(48 * 1024);
    RouteListMenu.lowestKnownBytes = 0;
    RouteListMenu.loadLowestKnown();

    var shown = RouteListMenu.lowestKnownBytes == 48 * 1024 && RouteListMenu.memoryText().equals("low 48 KB");
    Application.Storage.deleteValue(RouteListMenu.MEMORY_STORAGE_KEY);
    RouteListMenu.lowestKnownBytes = 0;

    return shown;
}

(:test)
function withoutAMeasurementTheMemoryLineSaysSo(logger as Test.Logger) as Boolean {
    Locale.current = Locale.ENGLISH;
    Application.Storage.deleteValue(RouteListMenu.MEMORY_STORAGE_KEY);
    RouteListMenu.loadLowestKnown();

    return RouteListMenu.lowestKnownBytes == 0 && RouteListMenu.memoryText().equals("not measured");
}

(:test)
function aBrokenStoredMemoryValueIsIgnored(logger as Test.Logger) as Boolean {
    Application.Storage.setValue(RouteListMenu.MEMORY_STORAGE_KEY, "x");
    RouteListMenu.loadLowestKnown();
    var ignored = RouteListMenu.lowestKnownBytes == 0;
    Application.Storage.deleteValue(RouteListMenu.MEMORY_STORAGE_KEY);

    return ignored;
}
