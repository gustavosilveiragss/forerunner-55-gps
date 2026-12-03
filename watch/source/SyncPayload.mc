import Toybox.Lang;

// Confere o formato das respostas do servidor antes de qualquer uso.
module SyncPayload {
    // A lista precisa ter uma posição por vaga, cada uma nula ou com os campos de uma rota.
    function remoteRoutes(data as Dictionary or String or Null) as Array<Dictionary?>? {
        if (!(data instanceof Dictionary)) {
            return null;
        }

        var routes = data[RouteFields.ROUTES];
        if (!(routes instanceof Array) || routes.size() != RouteStore.SLOT_COUNT) {
            return null;
        }

        for (var index = 0; index < routes.size(); index++) {
            var entry = routes[index];
            if (entry != null && !(entry instanceof Dictionary)) {
                return null;
            }
        }

        return routes as Array<Dictionary?>;
    }

    function isValidRoute(data as Dictionary or String or Null) as Boolean {
        if (!(data instanceof Dictionary)) {
            return false;
        }

        var fields =
            [data[RouteFields.NAME], data[RouteFields.UPDATED_AT], data[RouteFields.ENCODED]] as Array<Object?>;
        for (var index = 0; index < fields.size(); index++) {
            if (!isFilledText(fields[index])) {
                return false;
            }
        }

        return true;
    }

    // Um nome por curva, na ordem das curvas. Sem o campo, ou sem ser uma lista de textos, a rota fica sem nomes.
    function streets(data as Dictionary) as Array<String>? {
        var value = data[RouteFields.STREETS];
        if (!(value instanceof Array)) {
            return null;
        }

        for (var index = 0; index < value.size(); index++) {
            if (!(value[index] instanceof String)) {
                return null;
            }
        }

        return value as Array<String>;
    }

    function isFilledText(value as Object?) as Boolean {
        return value instanceof String && value.length() > 0;
    }
}
