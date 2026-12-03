import Toybox.Lang;
import Toybox.Math;
import Toybox.Position;

// A largada pede só GPS usável. Perto da rota ela começa do primeiro ponto ou do trecho onde o ciclista está. Longe
// dela, o status FAR avisa a distância e a pedalada começa mesmo assim, para a volta à rota já sair gravada e guiada.
module StartGate {
    const START_RADIUS_METERS = 100;
    const SEARCHING = 0;
    const FAR = 1;
    const READY = 2;
    const LOCATING = 3;
    const HINT_WAIT = 0;
    const HINT_WEAK = 1;
    const HINT_NONE = 2;
    // Sem nenhuma posição depois disso, o aviso passa de "aguarde" para "sem sinal".
    const NO_SIGNAL_AFTER_SECONDS = 60;
    // O relógio só entrega a primeira posição quando já há sinal, o que leva de 10 a 30 s ao ar livre.
    const FIX_GRACE_MILLISECONDS = 10000;

    // A origem da grade local é o primeiro ponto da rota.
    function metersToStart(route as Track, latMicrodegrees as Number, lonMicrodegrees as Number) as Number {
        var x = route.localX(lonMicrodegrees);
        var y = route.localY(latMicrodegrees);
        return (Math.sqrt(x * x + y * y) as Float).toNumber();
    }

    function isUsable(accuracy as Number?) as Boolean {
        return accuracy != null && accuracy >= Position.QUALITY_USABLE;
    }

    // O que dizer enquanto a posição não vem: aguarde, sinal fraco (chegou posição ruim há pouco) ou sem sinal após um
    // minuto sem nada.
    function searchHint(searchSeconds as Number, hasPoorPosition as Boolean) as Number {
        if (hasPoorPosition) {
            return HINT_WEAK;
        }

        return searchSeconds >= NO_SIGNAL_AFTER_SECONDS ? HINT_NONE : HINT_WAIT;
    }

    // metersFromRoute é a distância até a linha da rota, ou null até o localizador terminar a primeira varredura.
    function status(hasUsableFix as Boolean, metersToStart as Number, metersFromRoute as Number?) as Number {
        if (!hasUsableFix) {
            return SEARCHING;
        }

        if (metersToStart <= START_RADIUS_METERS) {
            return READY;
        }

        if (metersFromRoute == null) {
            return LOCATING;
        }

        return metersFromRoute <= START_RADIUS_METERS ? READY : FAR;
    }

    function canStart(status as Number) as Boolean {
        return status == READY || status == FAR;
    }

    // Perto do primeiro ponto a pedalada começa do início. Longe dele, de onde o localizador achou o ciclista.
    function startAlong(metersToStart as Number, locatedAlong as Float) as Float {
        return metersToStart <= START_RADIUS_METERS ? 0.0f : locatedAlong;
    }
}
