import Toybox.Lang;
import Toybox.Test;

(:test)
function roundsLikeTheDisplay(logger as Test.Logger) as Boolean {
    return (
        Distance.rounded(62) == 60 &&
        Distance.rounded(63) == 65 &&
        Distance.rounded(104) == 100 &&
        Distance.rounded(106) == 110
    );
}

(:test)
function distanceBelowOneKilometerUsesMeters(logger as Test.Logger) as Boolean {
    Locale.current = Locale.ENGLISH;

    return Distance.format(850).equals("850 m");
}

(:test)
function distanceFromOneKilometerUsesTenths(logger as Test.Logger) as Boolean {
    Locale.current = Locale.ENGLISH;

    return Distance.format(1000).equals("1.0 km") && Distance.format(12340).equals("12.3 km");
}

(:test)
function shortDistancesDropTheTenthsFromTenKilometers(logger as Test.Logger) as Boolean {
    Locale.current = Locale.ENGLISH;

    return (
        Distance.formatShort(850).equals("850 m") &&
        Distance.formatShort(3240).equals("3.2 km") &&
        Distance.formatShort(9949).equals("9.9 km") &&
        Distance.formatShort(10000).equals("10 km") &&
        Distance.formatShort(12499).equals("12 km") &&
        Distance.formatShort(12500).equals("13 km") &&
        Distance.formatShort(100000).equals("100 km")
    );
}

(:test)
function displayedDistancesStepByFiveThenByTen(logger as Test.Logger) as Boolean {
    Locale.current = Locale.ENGLISH;

    return (
        Distance.forDisplay(0).equals("0 m") &&
        Distance.forDisplay(32).equals("30 m") &&
        Distance.forDisplay(33).equals("35 m") &&
        Distance.forDisplay(97).equals("95 m") &&
        Distance.forDisplay(99).equals("100 m") &&
        Distance.forDisplay(104).equals("100 m") &&
        Distance.forDisplay(105).equals("110 m") &&
        Distance.forDisplay(996).equals("1.0 km") &&
        Distance.forDisplay(2540).equals("2.5 km")
    );
}

(:test)
function theDecimalSeparatorFollowsTheLanguage(logger as Test.Logger) as Boolean {
    Locale.current = Locale.PORTUGUESE;
    var portuguese = Distance.format(1600).equals("1,6 km");
    Locale.current = Locale.ENGLISH;

    return portuguese && Distance.format(1600).equals("1.6 km");
}
