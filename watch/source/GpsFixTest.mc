import Toybox.Lang;
import Toybox.Test;

(:test)
function headingBecomesAUnitVectorWhenMoving(logger as Test.Logger) as Boolean {
    var fix = new GpsFix();

    fix.setHeading(0.0f, 5.0f);
    var north = TestMath.isNear(fix.headingNorth, 1, 0.001) && TestMath.isNear(fix.headingEast, 0, 0.001);

    fix.setHeading(1.5707964f, 5.0f);
    return north && TestMath.isNear(fix.headingEast, 1, 0.001) && TestMath.isNear(fix.headingNorth, 0, 0.001);
}

(:test)
function headingIsZeroWhenSlowOrUnknown(logger as Test.Logger) as Boolean {
    var fix = new GpsFix();
    var slowZero = HeadingChecks.isZeroAfter(fix, 1.0f, 1.0f);
    var noSpeed = HeadingChecks.isZeroAfter(fix, 1.0f, null);
    var noHeading = HeadingChecks.isZeroAfter(fix, null, 5.0f);

    return slowZero && noSpeed && noHeading;
}

(:test)
module HeadingChecks {
    function isZeroAfter(fix as GpsFix, radians as Float?, speed as Float?) as Boolean {
        fix.setHeading(0.0f, 5.0f);
        fix.setHeading(radians, speed);

        return fix.headingEast == 0.0f && fix.headingNorth == 0.0f;
    }
}

(:test)
function headingStartsAtOneAndAHalfMetersPerSecond(logger as Test.Logger) as Boolean {
    var fix = new GpsFix();

    fix.setHeading(0.0f, 1.49f);
    var below = fix.headingNorth == 0.0f;

    fix.setHeading(0.0f, 1.5f);
    return below && fix.headingNorth == 1.0f;
}
