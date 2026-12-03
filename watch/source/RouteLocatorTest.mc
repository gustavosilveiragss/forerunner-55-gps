import Toybox.Lang;
import Toybox.Test;

(:test)
module LocatorTestRoutes {
    const LONG_POINTS = 1500;
    const LONG_SPACING_METERS = 10;

    // Uma reta de 1500 pontos a 10 m um do outro, para a varredura precisar de mais de um passo.
    function longStraight() as Track {
        var route = new Track(LONG_POINTS, 10000000, 20000000);
        for (var index = 1; index < LONG_POINTS; index++) {
            route.pointsX[index] = 0.0f;
            route.pointsY[index] = (index * LONG_SPACING_METERS).toFloat();
            route.distances[index] = route.pointsY[index];
        }

        return route;
    }

    function finish(locator as RouteLocator, x as Number, y as Number) as RouteLocator {
        locator.step(x.toFloat(), y.toFloat());
        return locator;
    }
}

(:test)
function locatesAFixOnTheLastLegOfARoute(logger as Test.Logger) as Boolean {
    var locator = LocatorTestRoutes.finish(new RouteLocator(TrackTestRoutes.track(TrackTestRoutes.ELBOW)), 200, 310);

    return (
        locator.hasResult &&
        TestMath.isNear(locator.along, 500, TestMath.METERS_TOLERANCE) &&
        TestMath.isNear(locator.distanceMeters, 10, 0.5)
    );
}

(:test)
function locatesAFixFarFromTheRouteWithItsDistance(logger as Test.Logger) as Boolean {
    var locator = LocatorTestRoutes.finish(new RouteLocator(TrackTestRoutes.track(TrackTestRoutes.ELBOW)), -300, 150);

    return locator.hasResult && TestMath.isNear(locator.distanceMeters, 300, TestMath.METERS_TOLERANCE);
}

(:test)
function onAnOutAndBackStreetTheFirstLegWins(logger as Test.Logger) as Boolean {
    var locator = LocatorTestRoutes.finish(
        new RouteLocator(TrackTestRoutes.track(TrackTestRoutes.OUT_AND_BACK)),
        0,
        250
    );

    return TestMath.isNear(locator.along, 250, TestMath.METERS_TOLERANCE);
}

(:test)
function aLongRouteTakesMoreThanOneStepAndThenPublishes(logger as Test.Logger) as Boolean {
    var locator = new RouteLocator(LocatorTestRoutes.longStraight());
    locator.step(3.0f, 14000.0f);
    var waitedForTheLastStep = !locator.hasResult;
    locator.step(3.0f, 14000.0f);
    locator.step(3.0f, 14000.0f);

    return (
        waitedForTheLastStep &&
        locator.hasResult &&
        TestMath.isNear(locator.along, 14000, TestMath.METERS_TOLERANCE) &&
        TestMath.isNear(locator.distanceMeters, 3, 0.5)
    );
}

(:test)
function forgettingDropsTheResultAndScansAgain(logger as Test.Logger) as Boolean {
    var locator = LocatorTestRoutes.finish(new RouteLocator(TrackTestRoutes.track(TrackTestRoutes.ELBOW)), 200, 310);
    locator.forget();
    var dropped = !locator.hasResult;
    locator.step(0.0f, 100.0f);

    return dropped && locator.hasResult && TestMath.isNear(locator.along, 100, TestMath.METERS_TOLERANCE);
}

(:test)
function movingFarInTheMiddleOfAPassRestartsIt(logger as Test.Logger) as Boolean {
    var locator = new RouteLocator(LocatorTestRoutes.longStraight());
    locator.step(0.0f, 100.0f);
    locator.step(0.0f, 5000.0f);
    locator.step(0.0f, 5000.0f);
    var stillScanning = !locator.hasResult;
    locator.step(0.0f, 5000.0f);

    return stillScanning && locator.hasResult && TestMath.isNear(locator.along, 5000, TestMath.METERS_TOLERANCE);
}
