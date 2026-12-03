import Toybox.Lang;

// Como o GPS emulado se comporta numa vaga. Tempos em segundos desde que o GPS foi ligado.
class EmuScenario {
    public var coldSeconds as Number;
    public var speed as Float = 10.0f;
    // Quanto o ciclista espera parado na largada depois da primeira posição.
    public var moveDelaySeconds as Number = 12;
    // Até esse tempo depois da primeira posição a qualidade alterna entre boa e fraca.
    public var flapSeconds as Number = 0;
    // Perde o sinal por tunnelSeconds, começando tunnelAfterMoveSeconds depois de o ciclista sair.
    public var tunnelAfterMoveSeconds as Number = -1;
    public var tunnelSeconds as Number = 0;
    // Trecho da rota, em percentual do comprimento, que o ciclista percorre afastado 60 m dela.
    public var detourFromPercent as Number = -1;
    public var detourToPercent as Number = -1;
    public var detourMeters as Float = 60.0f;
    // Onde o ciclista aparece, em percentual da rota, e a que distância lateral dela. O afastamento some nos primeiros
    // rejoinMeters pedalados, como quem larga ao lado da rua e entra nela.
    public var startPercent as Number = 0;
    public var startOffsetMeters as Float = 0.0f;
    public var rejoinMeters as Float = 120.0f;

    function initialize(cold as Number) {
        coldSeconds = cold;
    }
}

// Um roteiro por vaga: o nome da vaga na lista diz qual é.
module EmuScenarios {
    const NAMES = [
        "1 partida fria",
        "2 sinal oscila",
        "3 túnel",
        "4 fora da linha",
        "5 sem sinal",
        "6 meio da rota",
        "7 a 70 m da rota",
        "8 desvio longo",
        "9 longe da rota",
    ];

    function name(slot as Number) as String {
        return slot <= NAMES.size() ? NAMES[slot - 1] : "vaga " + slot;
    }

    function build(slot as Number) as EmuScenario {
        var scenario = new EmuScenario(8);

        if (slot == 1) {
            scenario.coldSeconds = 15;
        } else if (slot == 2) {
            scenario.flapSeconds = 40;
            scenario.moveDelaySeconds = 70;
        } else if (slot == 3) {
            scenario.tunnelAfterMoveSeconds = 30;
            scenario.tunnelSeconds = 20;
        } else if (slot == 4) {
            scenario.detourFromPercent = 5;
            scenario.detourToPercent = 12;
        } else if (slot == 5) {
            scenario.coldSeconds = 90;
        } else if (slot == 6) {
            scenario.startPercent = 80;
            scenario.speed = 15.0f;
        } else if (slot == 7) {
            scenario.startPercent = 80;
            scenario.startOffsetMeters = 70.0f;
            scenario.speed = 12.0f;
        } else if (slot == 8) {
            scenario.detourFromPercent = 5;
            scenario.detourToPercent = 12;
            scenario.detourMeters = 200.0f;
        } else {
            scenario.startPercent = 40;
            scenario.startOffsetMeters = 500.0f;
            scenario.rejoinMeters = 400.0f;
            scenario.speed = 15.0f;
        }

        return scenario;
    }
}
