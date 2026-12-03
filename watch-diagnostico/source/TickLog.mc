import Toybox.Application;
import Toybox.Lang;
import Toybox.Time;

module TickLog {
    function save(ticks as Number) as Void {
        Application.Storage.setValue("tickCount", ticks);
        Application.Storage.setValue("tickLast", Time.now().value());
        Application.Storage.setValue("tickClean", false);
    }

    function markClean() as Void {
        Application.Storage.setValue("tickClean", true);
    }

    function previous() as Array<String> {
        var count = Application.Storage.getValue("tickCount") as Number?;
        var last = Application.Storage.getValue("tickLast") as Number?;
        var clean = Application.Storage.getValue("tickClean") as Boolean?;
        if (count == null || last == null) {
            return ["sem sessao anterior"] as Array<String>;
        }

        var age = Time.now().value() - last;
        return (
            ["anterior: " + count + " ticks", "parou ha " + age + " s", "onStop: " + (clean == true ? "sim" : "NAO")] as
            Array<String>
        );
    }
}
