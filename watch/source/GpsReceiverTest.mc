import Toybox.Lang;
import Toybox.Position;
import Toybox.Test;

module GpsTestFixes {
    const LAT = -20.0386d;
    const LON = -45.2782d;
    const START = 100000;

    function feed(receiver as GpsReceiver, quality as Number, nowMilliseconds as Number) as GpsReceiver {
        receiver.accept(quality, [LAT, LON] as Array<Double>, 1.0f, 5.0f, nowMilliseconds);
        return receiver;
    }
}

(:test)
function noEventMeansNoFix(logger as Test.Logger) as Boolean {
    var receiver = new GpsReceiver();
    var grace = StartGate.FIX_GRACE_MILLISECONDS;

    return (
        !receiver.hasUsableFix &&
        receiver.accuracy == Position.QUALITY_NOT_AVAILABLE &&
        !receiver.hasRecentFix(0, grace) &&
        !receiver.hasRecentEvent(0, grace)
    );
}

(:test)
function usableQualityWithAPositionGivesAFix(logger as Test.Logger) as Boolean {
    var receiver = GpsTestFixes.feed(new GpsReceiver(), Position.QUALITY_GOOD, GpsTestFixes.START);

    return (
        receiver.hasUsableFix &&
        receiver.fix.latMicrodegrees == -20038600 &&
        receiver.fix.lonMicrodegrees == -45278200 &&
        receiver.positionCount == 1
    );
}

(:test)
function poorQualityOrMissingPositionIsNotAFix(logger as Test.Logger) as Boolean {
    var poor = GpsTestFixes.feed(new GpsReceiver(), Position.QUALITY_POOR, GpsTestFixes.START);
    var withoutPosition = new GpsReceiver();
    withoutPosition.accept(Position.QUALITY_GOOD, null, null, null, GpsTestFixes.START);

    return (
        !poor.hasUsableFix &&
        poor.fix.latMicrodegrees == 0 &&
        !poor.hasRecentFix(GpsTestFixes.START, StartGate.FIX_GRACE_MILLISECONDS) &&
        !withoutPosition.hasUsableFix
    );
}

(:test)
function aPoorSampleDoesNotRenewTheGraceOfTheLastUsableFix(logger as Test.Logger) as Boolean {
    var grace = StartGate.FIX_GRACE_MILLISECONDS;
    var receiver = GpsTestFixes.feed(new GpsReceiver(), Position.QUALITY_GOOD, GpsTestFixes.START);
    GpsTestFixes.feed(receiver, Position.QUALITY_POOR, GpsTestFixes.START + 4000);

    return (
        !receiver.hasUsableFix &&
        receiver.hasRecentFix(GpsTestFixes.START + grace, grace) &&
        !receiver.hasRecentFix(GpsTestFixes.START + grace + 1, grace)
    );
}

(:test)
function anyPositionCountsAsARecentEvent(logger as Test.Logger) as Boolean {
    var grace = StartGate.FIX_GRACE_MILLISECONDS;
    var receiver = GpsTestFixes.feed(new GpsReceiver(), Position.QUALITY_POOR, GpsTestFixes.START);

    return (
        receiver.hasRecentEvent(GpsTestFixes.START + grace, grace) &&
        !receiver.hasRecentEvent(GpsTestFixes.START + grace + 1, grace)
    );
}

(:test)
function theListenerIsCalledOncePerPosition(logger as Test.Logger) as Boolean {
    var counter = new GpsTestCounter();
    var receiver = new GpsReceiver();
    receiver.listen(counter.method(:onFix));
    GpsTestFixes.feed(receiver, Position.QUALITY_GOOD, GpsTestFixes.START);
    GpsTestFixes.feed(receiver, Position.QUALITY_POOR, GpsTestFixes.START + 1000);

    return counter.calls == 2;
}

(:test)
class GpsTestCounter {
    public var calls as Number = 0;

    function onFix() as Void {
        calls++;
    }
}
