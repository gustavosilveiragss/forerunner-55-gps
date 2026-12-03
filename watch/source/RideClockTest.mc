import Toybox.Lang;
import Toybox.Test;

(:test)
function countsFromTheStart(logger as Test.Logger) as Boolean {
    var clock = new RideClock(1000);
    return clock.elapsedSeconds(1000) == 0 && clock.elapsedSeconds(1075) == 75 && !clock.isPaused();
}

(:test)
function pausedTimeDoesNotCount(logger as Test.Logger) as Boolean {
    var clock = new RideClock(1000);
    clock.pause(1100);
    var frozen = clock.elapsedSeconds(1400) == 100 && clock.isPaused();
    clock.resume(1400);

    return frozen && clock.elapsedSeconds(1450) == 150 && !clock.isPaused();
}

(:test)
function pausingTwiceOrResumingWithoutPauseChangesNothing(logger as Test.Logger) as Boolean {
    var clock = new RideClock(1000);
    clock.resume(1010);
    clock.pause(1100);
    clock.pause(1200);
    clock.resume(1300);

    return clock.elapsedSeconds(1300) == 100;
}
