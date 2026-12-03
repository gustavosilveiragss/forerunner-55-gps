import Toybox.Application;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

class BikeGpsApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
        RouteStore.migrate();
        Locale.load();
        Activities.load();
        Emu.seedRoutes();
        Log.shared.begin(Time.now().value().toString());
        Log.write("app", "start " + deviceSummary());
        Log.shared.sendPending();
    }

    private function deviceSummary() as String {
        var settings = System.getDeviceSettings();
        var monkey = settings.monkeyVersion as Array<Number>;
        var firmware = settings.firmwareVersion as Array<Number>;
        return (
            "monkey=" +
            monkey[0] +
            "." +
            monkey[1] +
            "." +
            monkey[2] +
            " fw=" +
            firmware[0] +
            "." +
            firmware[1] +
            " phone=" +
            (settings.phoneConnected ? 1 : 0) +
            " bat=" +
            System.getSystemStats().battery.toNumber() +
            " free=" +
            System.getSystemStats().freeMemory
        );
    }

    function onStop(state as Dictionary?) as Void {
        var ride = ActiveRide.current;
        if (ride != null) {
            Log.write("app", "stop with ride active");
            ride.finish(true);
        }
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var menu = RouteListMenu.build();
        return [menu, new RouteListDelegate(menu)];
    }
}
