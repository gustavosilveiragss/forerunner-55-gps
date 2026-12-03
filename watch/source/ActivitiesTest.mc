import Toybox.Activity;
import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;

(:test)
function theActivityIsCyclingUntilChosenAndIsKept(logger as Test.Logger) as Boolean {
    Application.Storage.deleteValue(Activities.STORAGE_KEY);
    Activities.current = Activities.HIKING;
    Activities.load();
    var byDefault = Activities.current == Activities.CYCLING;

    Activities.change(Activities.WALKING);
    Activities.current = Activities.CYCLING;
    Activities.load();
    var kept = Activities.current == Activities.WALKING;

    Application.Storage.setValue(Activities.STORAGE_KEY, 9);
    Activities.load();
    var unknown = Activities.current == Activities.CYCLING;

    Application.Storage.deleteValue(Activities.STORAGE_KEY);
    Activities.current = Activities.CYCLING;

    return byDefault && kept && unknown;
}

(:test)
function eachActivityHasItsOwnSportAndAlertsThatKeepTheLeadTime(logger as Test.Logger) as Boolean {
    var hasLeadTime = true;
    for (var activity = 0; activity < Activities.COUNT; activity++) {
        hasLeadTime =
            hasLeadTime &&
            Activities.farAlertMeters(activity) > Activities.nearAlertMeters(activity) &&
            Activities.minHeadingSpeed(activity) > 0.0f &&
            Activities.label(activity).length() > 0;
    }

    return (
        hasLeadTime &&
        Activities.sport(Activities.CYCLING) == Activity.SPORT_CYCLING &&
        Activities.sport(Activities.RUNNING) == Activity.SPORT_RUNNING &&
        Activities.sport(Activities.WALKING) == Activity.SPORT_WALKING &&
        Activities.sport(Activities.HIKING) == Activity.SPORT_HIKING
    );
}

(:test)
function slowerActivitiesWarnCloserAndTrustTheHeadingSooner(logger as Test.Logger) as Boolean {
    return (
        Activities.farAlertMeters(Activities.WALKING) < Activities.farAlertMeters(Activities.RUNNING) &&
        Activities.farAlertMeters(Activities.RUNNING) < Activities.farAlertMeters(Activities.CYCLING) &&
        Activities.minHeadingSpeed(Activities.WALKING) < Activities.minHeadingSpeed(Activities.CYCLING)
    );
}

(:test)
function aWalkerWarnsOfATurnAtThirtyMetersAndNotAtOneHundred(logger as Test.Logger) as Boolean {
    var guidance = TrackTestRoutes.guidance(TrackTestRoutes.ELBOW);
    guidance.farAlertMeters = Activities.farAlertMeters(Activities.WALKING);
    guidance.nearAlertMeters = Activities.nearAlertMeters(Activities.WALKING);
    var alerts = [] as Array<Number>;
    var positions = [150, 195, 270, 291] as Array<Number>;
    for (var index = 0; index < positions.size(); index++) {
        alerts.add(TrackTestRoutes.fix(guidance, 0, positions[index], 1001 + index).alert);
    }

    var expected = [0, 0, 1, 2] as Array<Number>;
    return alerts.toString().equals(expected.toString());
}

(:test)
function aSlowFixKeepsItsHeadingForAWalkerButNotForACyclist(logger as Test.Logger) as Boolean {
    var fix = new GpsFix();
    fix.setHeading(0.0f, 1.0f);
    var cyclist = fix.headingNorth == 0.0f;

    fix.minHeadingSpeed = Activities.minHeadingSpeed(Activities.WALKING);
    fix.setHeading(0.0f, 1.0f);

    return cyclist && fix.headingNorth == 1.0f;
}
