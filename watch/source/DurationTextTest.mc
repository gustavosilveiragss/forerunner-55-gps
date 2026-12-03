import Toybox.Lang;
import Toybox.Test;

(:test)
function durationsUnderAnHourShowMinutesAndSeconds(logger as Test.Logger) as Boolean {
    return (
        sameText(DurationText.format(0), "0:00") &&
        sameText(DurationText.format(9), "0:09") &&
        sameText(DurationText.format(754), "12:34") &&
        sameText(DurationText.format(3599), "59:59")
    );
}

(:test)
function durationsFromAnHourShowHours(logger as Test.Logger) as Boolean {
    return sameText(DurationText.format(3600), "1:00:00") && sameText(DurationText.format(3725), "1:02:05");
}

(:test)
function theClockPadsHoursAndMinutes(logger as Test.Logger) as Boolean {
    return sameText(DurationText.clock(7, 5), "07:05") && sameText(DurationText.clock(23, 59), "23:59");
}
