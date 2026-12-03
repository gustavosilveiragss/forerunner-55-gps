import Toybox.Activity;
import Toybox.Application;
import Toybox.Lang;

// Tipo de atividade escolhido no menu Configurações e guardado no Storage. Define o esporte gravado no .fit e o que
// depende do ritmo: a velocidade mínima para o rumo do GPS valer e a que distância a curva avisa. Os avisos saem com
// a mesma antecedência em tempo (uns 20 s o primeiro e uns 6 s o segundo) em todas as atividades.
module Activities {
    const CYCLING = 0;
    const RUNNING = 1;
    const WALKING = 2;
    const HIKING = 3;
    const COUNT = 4;
    const STORAGE_KEY = "activity";

    const SPORTS =
        [Activity.SPORT_CYCLING, Activity.SPORT_RUNNING, Activity.SPORT_WALKING, Activity.SPORT_HIKING] as
        Array<Activity.Sport>;
    const LABELS =
        [
            Rez.Strings.ActivityCycling,
            Rez.Strings.ActivityRunning,
            Rez.Strings.ActivityWalking,
            Rez.Strings.ActivityHiking,
        ] as Array<ResourceId>;
    const MIN_HEADING_SPEEDS = [1.5f, 1.2f, 0.8f, 0.6f] as Array<Float>;
    const FAR_ALERT_METERS = [100, 60, 30, 25] as Array<Number>;
    const NEAR_ALERT_METERS = [30, 20, 10, 8] as Array<Number>;

    var current as Number = CYCLING;

    function load() as Void {
        var stored = Application.Storage.getValue(STORAGE_KEY);
        current = isKnown(stored) ? stored as Number : CYCLING;
    }

    function change(activity as Number) as Void {
        current = isKnown(activity) ? activity : CYCLING;

        // Sem espaço no Storage a escolha vale até fechar o app.
        try {
            Application.Storage.setValue(STORAGE_KEY, current);
        } catch (exception) {}
    }

    function sport(activity as Number) as Activity.Sport {
        return SPORTS[activity];
    }

    function label(activity as Number) as String {
        return Text.load(LABELS[activity]);
    }

    function minHeadingSpeed(activity as Number) as Float {
        return MIN_HEADING_SPEEDS[activity];
    }

    function farAlertMeters(activity as Number) as Number {
        return FAR_ALERT_METERS[activity];
    }

    function nearAlertMeters(activity as Number) as Number {
        return NEAR_ALERT_METERS[activity];
    }

    function isKnown(value as Object?) as Boolean {
        if (!(value instanceof Number)) {
            return false;
        }

        return value >= 0 && value < COUNT;
    }
}
