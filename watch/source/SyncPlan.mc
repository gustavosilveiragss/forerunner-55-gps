import Toybox.Lang;

// Decide o que sincronizar. remote é a lista do servidor (null é vaga vazia), local é o updatedAt guardado por vaga.
module SyncPlan {
    function slotsToDownload(remote as Array<Dictionary?>, local as Array<String?>) as Array<Number> {
        var slots = [] as Array<Number>;
        for (var index = 0; index < remote.size(); index++) {
            var entry = remote[index];
            if (entry != null && isNewer(entry[RouteFields.UPDATED_AT] as String?, local[index])) {
                slots.add(index + 1);
            }
        }

        return slots;
    }

    function slotsToRemove(remote as Array<Dictionary?>, local as Array<String?>) as Array<Number> {
        var slots = [] as Array<Number>;
        for (var index = 0; index < remote.size(); index++) {
            if (remote[index] == null && local[index] != null) {
                slots.add(index + 1);
            }
        }

        return slots;
    }

    // Só o mais novo vence: lista ou rota velhas, de um servidor atrasado, não desfazem o que já está guardado.
    function isNewer(candidate as String?, current as String?) as Boolean {
        if (candidate == null) {
            return false;
        }

        return current == null || compare(candidate, current) > 0;
    }

    // Versões são ISO 8601 UTC de largura fixa, então a ordem dos bytes é a ordem do tempo.
    // String.compareTo não existe no fr55.
    function compare(first as String, second as String) as Number {
        var firstBytes = first.toUtf8Array();
        var secondBytes = second.toUtf8Array();
        var shared = firstBytes.size() < secondBytes.size() ? firstBytes.size() : secondBytes.size();
        for (var index = 0; index < shared; index++) {
            if (firstBytes[index] != secondBytes[index]) {
                return firstBytes[index] < secondBytes[index] ? -1 : 1;
            }
        }

        return firstBytes.size() - secondBytes.size();
    }
}
