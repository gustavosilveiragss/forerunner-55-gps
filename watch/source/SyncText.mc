import Toybox.Communications;
import Toybox.Lang;

module SyncText {
    const HTTP_UNAUTHORIZED = 401;

    function downloading(index as Number, total as Number) as String {
        return Text.format(Rez.Strings.StatusDownloading, [index, total] as Array<Number>);
    }

    function failure(code as Number) as String {
        if (code == HTTP_UNAUTHORIZED) {
            return Text.load(Rez.Strings.StatusRejected);
        }

        if (code == Communications.BLE_CONNECTION_UNAVAILABLE) {
            return Text.load(Rez.Strings.StatusNoPhone);
        }

        return Text.format(Rez.Strings.StatusError, [code] as Array<Number>);
    }
}
