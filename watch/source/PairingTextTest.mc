import Toybox.Lang;
import Toybox.Test;

(:test)
function pairingCodeIsShownInTwoGroups(logger as Test.Logger) as Boolean {
    return PairingText.spaced("K7M4QX").equals("K7M 4QX");
}

(:test)
function shortPairingTextIsLeftAlone(logger as Test.Logger) as Boolean {
    return PairingText.spaced("K7M").equals("K7M") && PairingText.spaced("").equals("");
}
