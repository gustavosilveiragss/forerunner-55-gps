import Toybox.Application.Storage;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;

// Diário de bordo do app. Cada linha vai para o console do simulador e para uma fila na RAM, e a fila sobe para o
// servidor (POST /api/logs, lido por scripts/fetch-log.sh) com o celular conectado. Um diário por abertura do app. Ao
// encerrar a pedalada, as linhas mais novas que ainda não subiram são guardadas no Storage antes do envio e só somem
// quando o servidor confirma. A sobra sobe na próxima abertura do app.
class FieldLog {
    const SEND_EVERY_SECONDS = 60;
    const SEND_TIMEOUT_SECONDS = 120;
    const CHAIN_BACKLOG_LINES = 20;
    const MAX_BODY_CHARS = 3500;
    const MAX_PENDING_CHARS = 5000;
    const PENDING_SEQUENCE = 500000;
    const HTTP_OK = 200;
    const PENDING_RIDE_KEY = "logPendingRide";
    const PENDING_LINES_KEY = "logPendingLines";

    private var buffer as LogBuffer = new LogBuffer();
    private var rideId as String = "";
    private var sequence as Number = 0;
    private var nextSendAt as Number = 0;
    private var sendingSince as Number = 0;
    private var isSending as Boolean = false;
    private var isDraining as Boolean = false;
    private var wasConnected as Boolean = true;
    private var isSendingPending as Boolean = false;

    function begin(id as String) as Void {
        rideId = id;
        nextSendAt = Time.now().value() + SEND_EVERY_SECONDS;
    }

    function write(tag as String, text as String) as Void {
        var line = Time.now().value() + " " + tag + " " + text;
        System.println(line);
        buffer.add(line);
    }

    function tick(nowSeconds as Number) as Void {
        if (isSending && nowSeconds - sendingSince > SEND_TIMEOUT_SECONDS) {
            isSending = false;
            buffer.release();
            write("log", "envio sem resposta, liberado");
        }

        if (nowSeconds >= nextSendAt) {
            nextSendAt = nowSeconds + SEND_EVERY_SECONDS;
            send();
        }
    }

    // Manda o que há agora, sem esperar o ritmo normal. Sem celular, não faz nada.
    function flush() as Void {
        send();
    }

    // Último envio da pedalada: guarda o que falta no Storage e manda tudo em partes.
    function finish() as Void {
        isDraining = true;
        keepPending();
        send();
    }

    // Sobe o que sobrou de uma pedalada anterior, se houver e se o celular estiver conectado.
    function sendPending() as Void {
        var ride = Storage.getValue(PENDING_RIDE_KEY) as String?;
        var lines = Storage.getValue(PENDING_LINES_KEY) as Array<String>?;
        var hasPending = ride != null && lines != null;
        if (!hasPending || isSendingPending || !canSend()) {
            return;
        }

        isSendingPending = true;
        var body = ({ "ride" => ride, "seq" => PENDING_SEQUENCE, "lines" => lines }) as Dictionary<Object, Object>;
        ServerApi.send("/api/logs", body, method(:onPendingResponse));
    }

    function onPendingResponse(code as Number, data as Dictionary or String or Null) as Void {
        isSendingPending = false;

        if (code != HTTP_OK) {
            write("log", "pendente falhou code=" + code);
            return;
        }

        clearPending();
    }

    function onResponse(code as Number, data as Dictionary or String or Null) as Void {
        isSending = false;

        if (code != HTTP_OK) {
            buffer.release();
            write("log", "envio falhou code=" + code + " lines=" + buffer.size());
            return;
        }

        buffer.confirm();
        sequence++;

        var hasBacklog = buffer.size() >= CHAIN_BACKLOG_LINES;
        if (buffer.size() > 0 && (isDraining || hasBacklog)) {
            send();
            return;
        }

        if (isDraining && buffer.size() == 0) {
            isDraining = false;
            clearPending();
        }
    }

    private function canSend() as Boolean {
        return System.getDeviceSettings().phoneConnected && ServerConfig.TOKEN.length() > 0;
    }

    private function send() as Void {
        if (isSending || buffer.size() == 0 || rideId.length() == 0) {
            return;
        }

        if (!canSend()) {
            noteConnection(false);
            return;
        }

        noteConnection(true);
        var dropped = buffer.takeDropped();
        if (dropped > 0) {
            write("log", "linhas perdidas=" + dropped);
        }

        var lines = buffer.take(MAX_BODY_CHARS);
        var body = ({ "ride" => rideId, "seq" => sequence, "lines" => lines }) as Dictionary<Object, Object>;
        sendingSince = Time.now().value();
        isSending = true;
        ServerApi.send("/api/logs", body, method(:onResponse));
    }

    // Registra só a troca de estado do celular, para o diário não encher de avisos iguais.
    private function noteConnection(isConnected as Boolean) as Void {
        if (isConnected != wasConnected) {
            wasConnected = isConnected;
            write("log", "celular conectado=" + (isConnected ? 1 : 0));
        }
    }

    private function keepPending() as Void {
        if (buffer.size() == 0) {
            return;
        }

        try {
            Storage.setValue(PENDING_RIDE_KEY, rideId);
            Storage.setValue(PENDING_LINES_KEY, buffer.newest(MAX_PENDING_CHARS) as Array<Storage.ValueType>);
        } catch (exception) {
            write("error", "pending " + exception.getErrorMessage());
        }
    }

    private function clearPending() as Void {
        Storage.deleteValue(PENDING_RIDE_KEY);
        Storage.deleteValue(PENDING_LINES_KEY);
    }
}

// Ponto único de escrita do diário, para qualquer tela chamar sem carregar o objeto.
module Log {
    var shared as FieldLog = new FieldLog();

    function write(tag as String, text as String) as Void {
        shared.write(tag, text);
    }
}
