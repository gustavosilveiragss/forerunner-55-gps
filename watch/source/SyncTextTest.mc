import Toybox.Communications;
import Toybox.Lang;
import Toybox.Test;

(:test)
function failureTextNamesTheKnownCauses(logger as Test.Logger) as Boolean {
    var english =
        SyncText.failure(401).equals("Token rejected") &&
        SyncText.failure(Communications.BLE_CONNECTION_UNAVAILABLE).equals("No phone");

    Locale.current = Locale.PORTUGUESE;
    var portuguese =
        SyncText.failure(401).equals("Token recusado") &&
        SyncText.failure(Communications.BLE_CONNECTION_UNAVAILABLE).equals("Sem celular");
    Locale.current = Locale.ENGLISH;

    return english && portuguese;
}

(:test)
function failureTextShowsTheCodeOtherwise(logger as Test.Logger) as Boolean {
    return SyncText.failure(500).equals("Error 500") && SyncText.failure(-402).equals("Error -402");
}

(:test)
function downloadingTextShowsProgress(logger as Test.Logger) as Boolean {
    var english = SyncText.downloading(2, 5).equals("Downloading 2 of 5");
    Locale.current = Locale.PORTUGUESE;
    var portuguese = SyncText.downloading(2, 5).equals("Baixando 2 de 5");
    Locale.current = Locale.ENGLISH;

    return english && portuguese;
}
