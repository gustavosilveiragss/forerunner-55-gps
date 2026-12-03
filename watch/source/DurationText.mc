import Toybox.Lang;

module DurationText {
    const SECONDS_PER_MINUTE = 60;
    const SECONDS_PER_HOUR = 3600;

    // 754 segundos viram "12:34" e 3725 viram "1:02:05".
    function format(totalSeconds as Number) as String {
        var hours = totalSeconds / SECONDS_PER_HOUR;
        var minutes = (totalSeconds % SECONDS_PER_HOUR) / SECONDS_PER_MINUTE;
        var seconds = (totalSeconds % SECONDS_PER_MINUTE).format("%02d");

        if (hours > 0) {
            return hours.toString() + ":" + minutes.format("%02d") + ":" + seconds;
        }

        return minutes.toString() + ":" + seconds;
    }

    function clock(hour as Number, minute as Number) as String {
        return hour.format("%02d") + ":" + minute.format("%02d");
    }
}
