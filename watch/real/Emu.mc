import Toybox.Lang;

// Compilação normal: sem emulação. A de emulação (watch/emu.jungle) troca este arquivo pelo de watch/emu/.
module Emu {
    const ACTIVE = false;

    function opened(slot as Number) as Void {}

    function startGps(receiver as GpsReceiver) as Void {}

    function stopGps() as Void {}

    function seedRoutes() as Void {}
}
