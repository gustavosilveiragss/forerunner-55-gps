import Toybox.Application;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.StringUtil;
import Toybox.System;
import Toybox.WatchUi;

const NETWORK_PROBE_URL = "https://bike.marmota.dev.br/probe";
const NETWORK_SIZES = [1024, 2048, 4096, 8192, 16384, 32768] as Array<Number>;
const NETWORK_SHAPES = ["base64", "numbers"] as Array<String>;
const NETWORK_SHAPE_LABELS = ["b64", "num"] as Array<String>;
const NETWORK_NUMBERS_MAX_BYTES = 8192;

class NetworkPage {
    private var report as Report = new Report("Rede: START inicia");
    private var results as Array<String> = [] as Array<String>;
    private var shapeIndex as Number = 0;
    private var sizeIndex as Number = 0;
    private var startedMs as Number = 0;
    private var running as Boolean = false;

    function open() as Void {
        var saved = Application.Storage.getValue("netLines") as Array<String>?;
        results = saved == null ? results : saved;
        refresh("anterior: " + lastStep());
        WatchUi.pushView(
            new ReportView(report),
            new ReportDelegate(report, method(:close), method(:start)),
            WatchUi.SLIDE_LEFT
        );
    }

    function start() as Void {
        if (running) {
            return;
        }

        running = true;
        results = [] as Array<String>;
        shapeIndex = 0;
        sizeIndex = 0;
        sendNext();
    }

    function close() as Void {
        running = false;
    }

    function onResponse(code as Number, data as Dictionary or String or Null) as Void {
        if (!running) {
            return;
        }

        var size = NETWORK_SIZES[sizeIndex];
        var elapsed = System.getTimer() - startedMs;
        var outcome = code == 200 ? describeSuccess(size, decodedSize(data), elapsed) : "erro " + code;
        results.add(NETWORK_SHAPE_LABELS[shapeIndex] + " " + size + " " + outcome);
        Application.Storage.setValue("netLines", results as Application.Storage.ValueType);
        advance();
        sendNext();
    }

    private function sendNext() as Void {
        while (!isDone() && isSkipped()) {
            advance();
        }

        if (isDone()) {
            running = false;
            markStep("fim ok");
            refresh("fim");
            return;
        }

        var shape = NETWORK_SHAPES[shapeIndex];
        var size = NETWORK_SIZES[sizeIndex];
        markStep(shape + " " + size);
        refresh("pedindo " + shape + " " + size);
        startedMs = System.getTimer();
        Communications.makeWebRequest(
            NETWORK_PROBE_URL,
            { "bytes" => size, "shape" => shape },
            {
                :method => Communications.HTTP_REQUEST_METHOD_GET,
                :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON,
            },
            method(:onResponse)
        );
    }

    private function describeSuccess(size as Number, decoded as Number, elapsed as Number) as String {
        return (decoded == size ? "" : "tam " + decoded + " ") + elapsed + "ms";
    }

    private function decodedSize(data as Dictionary or String or Null) as Number {
        if (!(data instanceof Dictionary)) {
            return -1;
        }

        var payload = data["d"];
        if (payload instanceof String) {
            var bytes =
                StringUtil.convertEncodedString(payload, {
                    :fromRepresentation => StringUtil.REPRESENTATION_STRING_BASE64,
                    :toRepresentation => StringUtil.REPRESENTATION_BYTE_ARRAY,
                }) as ByteArray;
            return bytes.size();
        }

        return payload instanceof Array ? payload.size() : -1;
    }

    private function advance() as Void {
        sizeIndex++;
        if (sizeIndex >= NETWORK_SIZES.size()) {
            sizeIndex = 0;
            shapeIndex++;
        }
    }

    private function isDone() as Boolean {
        return shapeIndex >= NETWORK_SHAPES.size();
    }

    private function isSkipped() as Boolean {
        return NETWORK_SHAPES[shapeIndex].equals("numbers") && NETWORK_SIZES[sizeIndex] > NETWORK_NUMBERS_MAX_BYTES;
    }

    private function refresh(status as String) as Void {
        var head = [status, "livre " + System.getSystemStats().freeMemory + " B"] as Array<String>;
        report.replace(head.addAll(results));
    }

    private function lastStep() as String {
        var step = Application.Storage.getValue("netStep") as String?;
        return step == null ? "nenhum" : step;
    }

    private function markStep(step as String) as Void {
        Application.Storage.setValue("netStep", step);
    }
}
