import Toybox.Communications;
import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;

// Baixa a lista do servidor e depois cada rota nova ou alterada, uma por vez. Para na primeira falha de rede.
// Só aceita resposta no estado que a espera, então resposta atrasada de um ciclo encerrado por timeout é ignorada.
class RouteSync {
    private const LIST_PATH = "/api/routes";
    private const ROUTE_PATH = "/api/routes/";
    private const HTTP_OK = 200;
    private const HTTP_NOT_FOUND = 404;
    private const TIMEOUT_MILLISECONDS = 30000;
    private const STATE_IDLE = 0;
    private const STATE_WAITING_LIST = 1;
    private const STATE_WAITING_ROUTE = 2;

    private var listener as (Method(status as String) as Void);
    private var timeout as Timer.Timer = new Timer.Timer();
    private var state as Number = STATE_IDLE;
    private var pending as Array<Number> = [] as Array<Number>;
    private var totalToDownload as Number = 0;
    private var removedCount as Number = 0;
    private var skippedCount as Number = 0;
    private var lowestFree as Number = 0;

    function initialize(statusListener as (Method(status as String) as Void)) {
        listener = statusListener;
    }

    // Menor memória livre vista durante o ciclo, em bytes. Zero quando ainda não houve ciclo.
    function lowestFreeBytes() as Number {
        return lowestFree;
    }

    function start() as Void {
        if (state != STATE_IDLE) {
            return;
        }

        totalToDownload = 0;
        removedCount = 0;
        skippedCount = 0;
        lowestFree = 0;
        sampleMemory();
        Log.write("sync", "start free=" + lowestFree);
        listener.invoke(Text.load(Rez.Strings.StatusQuerying));
        request(LIST_PATH, STATE_WAITING_LIST, method(:onList));
    }

    function onList(code as Number, data as Dictionary or String or Null) as Void {
        if (state != STATE_WAITING_LIST) {
            return;
        }

        timeout.stop();
        sampleMemory();

        if (code != HTTP_OK) {
            finish(SyncText.failure(code));
            return;
        }

        var remote = SyncPayload.remoteRoutes(data);
        if (remote == null) {
            finish(Text.load(Rez.Strings.StatusUnexpected));
            return;
        }

        var local = RouteStore.updatedAtBySlot();
        var removals = SyncPlan.slotsToRemove(remote, local);
        for (var index = 0; index < removals.size(); index++) {
            RouteStore.remove(removals[index]);
        }

        removedCount = removals.size();
        pending = SyncPlan.slotsToDownload(remote, local);
        totalToDownload = pending.size();
        downloadNextOrFinish();
    }

    function onRoute(code as Number, data as Dictionary or String or Null) as Void {
        if (state != STATE_WAITING_ROUTE) {
            return;
        }

        timeout.stop();
        sampleMemory();

        if (code == HTTP_NOT_FOUND) {
            skipCurrentSlot();
            return;
        }

        if (code != HTTP_OK) {
            finish(SyncText.failure(code));
            return;
        }

        if (!SyncPayload.isValidRoute(data)) {
            finish(Text.load(Rez.Strings.StatusUnexpected));
            return;
        }

        if (!saveIfNewer(pending[0], data as Dictionary)) {
            finish(Text.load(Rez.Strings.StatusSaveFailed));
            return;
        }

        sampleMemory();
        pending.remove(pending[0]);
        downloadNextOrFinish();
    }

    function onTimeout() as Void {
        if (state != STATE_IDLE) {
            finish(Text.load(Rez.Strings.StatusNoResponse));
        }
    }

    // Vaga apagada no servidor entre a lista e o pedido, ou lista atrasada. A próxima sincronização repete.
    private function skipCurrentSlot() as Void {
        skippedCount++;
        pending.remove(pending[0]);
        downloadNextOrFinish();
    }

    private function saveIfNewer(slot as Number, route as Dictionary) as Boolean {
        var version = route[RouteFields.UPDATED_AT] as String;
        if (!SyncPlan.isNewer(version, RouteStore.updatedAt(slot))) {
            return true;
        }

        var name = route[RouteFields.NAME] as String;
        var encoded = route[RouteFields.ENCODED] as String;
        return RouteStore.save(slot, name, version, encoded, SyncPayload.streets(route));
    }

    private function downloadNextOrFinish() as Void {
        if (pending.size() > 0) {
            var index = totalToDownload - pending.size() + 1;
            listener.invoke(SyncText.downloading(index, totalToDownload));
            request(ROUTE_PATH + pending[0], STATE_WAITING_ROUTE, method(:onRoute));
            return;
        }

        if (skippedCount > 0) {
            finish(Text.load(Rez.Strings.StatusIncomplete));
            return;
        }

        var changed = totalToDownload > 0 || removedCount > 0;
        finish(Text.load(changed ? Rez.Strings.StatusUpdated : Rez.Strings.StatusUpToDate));
    }

    private function finish(status as String) as Void {
        Log.write(
            "sync",
            "fim baixadas=" +
                totalToDownload +
                " removidas=" +
                removedCount +
                " ignoradas=" +
                skippedCount +
                " menorLivre=" +
                lowestFree
        );
        timeout.stop();
        state = STATE_IDLE;
        listener.invoke(status);
        Log.shared.flush();
    }

    private function request(
        path as String,
        waitingState as Number,
        callback as (Method(code as Number, data as Dictionary or String or Null) as Void)
    ) as Void {
        state = waitingState;
        timeout.start(method(:onTimeout), TIMEOUT_MILLISECONDS, false);
        ServerApi.request(path, Communications.HTTP_REQUEST_METHOD_GET, callback);
    }

    private function sampleMemory() as Void {
        var free = System.getSystemStats().freeMemory;
        lowestFree = lowestFree == 0 || free < lowestFree ? free : lowestFree;
    }
}
