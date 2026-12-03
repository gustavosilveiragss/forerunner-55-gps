import Toybox.Lang;
import Toybox.StringUtil;

// Rotas geradas pelo codificador do site (origem lat 10, lon 20), as mesmas que o servidor entrega.
(:test)
module TrackTestRoutes {
    // 300 m ao norte, 400 m a leste, 200 m ao sul. Curvas à direita nos pontos 6 e 14.
    const ELBOW =
        "ARMAgJaYAAAtMQHCAQAAwQEAAMIBAADCAQAAwQEAAMIBAAAAAMkBAADIAQAAyQEAAMgBAADJAQAAyQEAAMgBAADJAT" +
        "7+AAA//gAAPv4AAD7+AAACAAYABQ4ABQ==";
    // 400 m ao norte com as sete manobras, uma por ponto de 1 a 7.
    const ALL_KINDS = "AQkAgJaYAAAtMQHCAQAAwQEAAMIBAADCAQAAwQEAAMIBAADCAQAAwQEAAAcAAQABAgACAwADBAAEBQAFBgAGBwAH";
    // Retângulo 100 m por 200 m que volta ao ponto de partida. Curvas à direita nos pontos 4, 6 e 10.
    const LOOP =
        "AQ0AgJaYAAAtMQHCAQAAwQEAAMIBAADCAQAAAADJAQAAyAE+/gAAPv4AAD/+AAA+/gAAAAA4/gAAN/4DAAQABQYABQ" + "oABQ==";
    // 500 m ao norte e 500 m de volta pela mesma rua. Retorno no ponto 10.
    const OUT_AND_BACK =
        "ARUAgJaYAAAtMQHCAQAAwQEAAMIBAADCAQAAwQEAAMIBAADCAQAAwQEAAMIBAADCAQAAPv4AAD7+AAA//gAAPv4AAD" +
        "7+AAA//gAAPv4AAD7+AAA//gAAPv4AAAEACgAH";

    // 500 m ao norte, 4 m para o lado e 500 m de volta numa perna paralela. Retorno no ponto 2.
    const NARROW_RETURN = "AQQAgJaYAAAtMQGREQAAAAAlAG/uAAABAAIABw==";
    // O mesmo percurso com a perna da volta a 12 m.
    const WIDE_RETURN = "AQQAgJaYAAAtMQGREQAAAABuAG/uAAABAAIABw==";

    const ELBOW_FIRST_CORNER = 300;
    const ELBOW_SECOND_CORNER = 700;
    const ELBOW_EAST = 400;

    function bytes(encoded as String) as ByteArray {
        var options = {
            :fromRepresentation => StringUtil.REPRESENTATION_STRING_BASE64,
            :toRepresentation => StringUtil.REPRESENTATION_BYTE_ARRAY,
        };
        return StringUtil.convertEncodedString(encoded, options) as ByteArray;
    }

    function track(encoded as String) as Track {
        var builder = new TrackBuilder(new ByteReader(bytes(encoded)));
        builder.step(RouteFormat.MAX_BYTES);
        return builder.result();
    }

    function elbowBytes() as ByteArray {
        return bytes(ELBOW);
    }

    function isRejected(candidate as ByteArray) as Boolean {
        return !RouteFormat.isValid(new ByteReader(candidate));
    }

    function progress(encoded as String) as RouteProgress {
        return new RouteProgress(track(encoded));
    }

    function guidance(encoded as String) as Guidance {
        return new Guidance(track(encoded), 1000);
    }

    // Uma posição na grade local, em metros a leste e ao norte da largada.
    function fix(subject as Guidance, x as Number, y as Number, nowSeconds as Number) as Guidance {
        subject.onLocalFix(x.toFloat(), y.toFloat(), 0.0f, 0.0f, nowSeconds);
        return subject;
    }

    // Percorre a rota ELBOW de 100 em 100 m até a distância dada, como quem pedala desde a largada.
    function walkElbow(subject as Guidance, meters as Number) as Guidance {
        for (var step = 0; step <= meters; step += 100) {
            fix(subject, elbowX(step), elbowY(step), 1000);
        }

        return subject;
    }

    function elbowX(meters as Number) as Number {
        if (meters <= ELBOW_FIRST_CORNER) {
            return 0;
        }

        return meters <= ELBOW_SECOND_CORNER ? meters - ELBOW_FIRST_CORNER : ELBOW_EAST;
    }

    function elbowY(meters as Number) as Number {
        if (meters <= ELBOW_FIRST_CORNER) {
            return meters;
        }

        return meters <= ELBOW_SECOND_CORNER ? ELBOW_FIRST_CORNER : ELBOW_FIRST_CORNER - (meters - ELBOW_SECOND_CORNER);
    }

    // Percorre a linha x=0 de 100 em 100 m, para a rota que sobe reta a partir da largada.
    function walkNorth(subject as RouteProgress, meters as Number) as RouteProgress {
        for (var step = 0; step <= meters; step += 100) {
            subject.update(0.0f, step.toFloat(), 0.0f, 0.0f);
        }

        return subject;
    }
}
