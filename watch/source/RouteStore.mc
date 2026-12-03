import Toybox.Application;
import Toybox.Lang;

// Rotas guardadas no relógio. Por vaga (1 a 10): "meta" com nome e updatedAt, "route" com a rota em base64 e, se o
// servidor achou nomes, "streets" com um nome por curva. Invariante: meta presente significa rota presente e da mesma
// versão. Os nomes são opcionais: se não couberem, a rota fica sem eles.
module RouteStore {
    const SLOT_COUNT = 10;
    const SCHEMA_VERSION = 1;
    const SCHEMA_KEY = "schema";
    const META_PREFIX = "meta";
    const ROUTE_PREFIX = "route";
    const STREETS_PREFIX = "streets";

    // Formato novo apaga o que versões anteriores guardaram, para não ocupar o Storage com lixo.
    function migrate() as Void {
        var version = Application.Storage.getValue(SCHEMA_KEY) as Number?;
        if (version == null || version != SCHEMA_VERSION) {
            Application.Storage.clearValues();
            Application.Storage.setValue(SCHEMA_KEY, SCHEMA_VERSION);
        }

        dropOrphans();
    }

    // Rota sem meta sobra de uma gravação ou remoção interrompida. Ocupa Storage e nada aponta para ela.
    function dropOrphans() as Void {
        for (var slot = 1; slot <= SLOT_COUNT; slot++) {
            if (Application.Storage.getValue(META_PREFIX + slot) != null) {
                continue;
            }

            deleteIfPresent(ROUTE_PREFIX + slot);
            deleteIfPresent(STREETS_PREFIX + slot);
        }
    }

    // Apagar chave que não existe também custa uma operação de Storage, e no começo do app são dez vagas.
    function deleteIfPresent(key as String) as Void {
        if (Application.Storage.getValue(key) != null) {
            Application.Storage.deleteValue(key);
        }
    }

    function name(slot as Number) as String? {
        var meta = Application.Storage.getValue(META_PREFIX + slot) as Dictionary?;
        return meta == null ? null : meta[RouteFields.NAME] as String?;
    }

    function updatedAt(slot as Number) as String? {
        var meta = Application.Storage.getValue(META_PREFIX + slot) as Dictionary?;
        return meta == null ? null : meta[RouteFields.UPDATED_AT] as String?;
    }

    function encoded(slot as Number) as String? {
        return Application.Storage.getValue(ROUTE_PREFIX + slot) as String?;
    }

    // Um nome por curva, vazio onde o servidor não achou. Lista vazia quando a rota não tem nomes.
    function streets(slot as Number) as Array<String> {
        var stored = Application.Storage.getValue(STREETS_PREFIX + slot) as Array<String>?;
        return stored == null ? [] as Array<String> : stored;
    }

    // Libera a vaga antes de gravar, para o valor novo não disputar espaço com o antigo. A rota entra antes da meta.
    // Se a gravação falhar, a vaga fica vazia e consistente, e a próxima sincronização tenta de novo.
    function save(
        slot as Number,
        routeName as String,
        routeUpdatedAt as String,
        routeEncoded as String,
        streetNames as Array<String>?
    ) as Boolean {
        remove(slot);

        var meta = ({}) as Dictionary<String, String>;
        meta[RouteFields.NAME] = routeName;
        meta[RouteFields.UPDATED_AT] = routeUpdatedAt;

        try {
            Application.Storage.setValue(ROUTE_PREFIX + slot, routeEncoded);
            saveStreets(slot, streetNames);
            Application.Storage.setValue(META_PREFIX + slot, meta as Application.Storage.ValueType);

            return true;
        } catch (exception) {
            remove(slot);
            return false;
        }
    }

    // Melhor esforço: sem espaço para os nomes, a rota segue sem eles.
    function saveStreets(slot as Number, streetNames as Array<String>?) as Void {
        if (streetNames == null) {
            return;
        }

        try {
            Application.Storage.setValue(STREETS_PREFIX + slot, streetNames as Array<Application.Storage.ValueType>);
        } catch (exception) {
            Application.Storage.deleteValue(STREETS_PREFIX + slot);
        }
    }

    // A meta sai antes da rota: se algo interromper no meio, o que sobra é uma rota órfã, que dropOrphans limpa.
    function remove(slot as Number) as Void {
        Application.Storage.deleteValue(META_PREFIX + slot);
        Application.Storage.deleteValue(ROUTE_PREFIX + slot);
        Application.Storage.deleteValue(STREETS_PREFIX + slot);
    }

    function updatedAtBySlot() as Array<String?> {
        var versions = [] as Array<String?>;
        for (var slot = 1; slot <= SLOT_COUNT; slot++) {
            versions.add(updatedAt(slot));
        }

        return versions;
    }
}
