import Toybox.Attention;
import Toybox.Lang;

// Um pulso longo avisa a 100 m da curva e três curtos a 30 m, para os dois serem distinguíveis no pulso.
module Vibration {
    const FAR_PULSE_MS = 500;
    const NEAR_PULSE_MS = 150;
    const NEAR_GAP_MS = 100;
    const FULL_STRENGTH = 100;
    const READY_PULSE_MS = 300;

    // Avisa que o GPS ficou pronto, para quem está de olho na rua e não no relógio.
    function ready() as Void {
        if (Attention has :vibrate) {
            Attention.vibrate(
                [new Attention.VibeProfile(FULL_STRENGTH, READY_PULSE_MS)] as Array<Attention.VibeProfile>
            );
        }
    }

    function play(alert as Number) as Void {
        if (alert == GuidanceAlert.NONE || !(Attention has :vibrate)) {
            return;
        }

        if (alert == GuidanceAlert.FAR) {
            Attention.vibrate([new Attention.VibeProfile(FULL_STRENGTH, FAR_PULSE_MS)] as Array<Attention.VibeProfile>);
            return;
        }

        var pulse = new Attention.VibeProfile(FULL_STRENGTH, NEAR_PULSE_MS);
        var gap = new Attention.VibeProfile(0, NEAR_GAP_MS);
        Attention.vibrate([pulse, gap, pulse, gap, pulse] as Array<Attention.VibeProfile>);
    }
}
