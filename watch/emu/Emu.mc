import Toybox.Lang;

// Compilação de emulação (watch/emu.jungle): o GPS vem de um roteiro e as vagas são semeadas com a rota de um
// GPX. A vaga que o ciclista abre escolhe o roteiro (EmuScenarios).
module Emu {
    const ACTIVE = true;

    var openedSlot as Number = 1;
    var feed as EmuFeed? = null;

    function opened(slot as Number) as Void {
        openedSlot = slot;
    }

    function startGps(receiver as GpsReceiver) as Void {
        stopGps();
        feed = new EmuFeed(receiver, openedSlot + EmuSet.OFFSET);
    }

    function stopGps() as Void {
        var running = feed;

        if (running != null) {
            running.stop();
            feed = null;
        }
    }

    // Cada execução do emulador começa no padrão, qualquer que seja o que a anterior escolheu em Configurações.
    function seedRoutes() as Void {
        Locale.change(Locale.ENGLISH);
        Activities.change(Activities.CYCLING);

        for (var slot = 1; slot <= RouteStore.SLOT_COUNT; slot++) {
            RouteStore.save(slot, EmuScenarios.name(slot + EmuSet.OFFSET), "emu", EmuRoute.ENCODED, EmuRoute.STREETS);
        }
    }
}
