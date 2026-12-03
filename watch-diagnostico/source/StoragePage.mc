import Toybox.Application;
import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

const STORAGE_TICK_MS = 250;
const STORAGE_VALUE_SIZES = [4096, 8192, 16384] as Array<Number>;
const STORAGE_CHUNK_BYTES = 4096;
const STORAGE_CAP_BYTES = 262144;
const STORAGE_HEAP_FACTOR = 4;
const STORAGE_MESSAGE_LENGTH = 18;
const STORAGE_PHASE_NAMES = ["valor unico", "enchendo", "limpando", "fim"] as Array<String>;

class StoragePage {
    private var report as Report = new Report("Storage: START inicia");
    private var timer as Timer.Timer = new Timer.Timer();
    private var results as Array<String> = [] as Array<String>;
    private var chunk as ByteArray = new [STORAGE_CHUNK_BYTES]b;
    private var phase as Number = 0;
    private var index as Number = 0;
    private var stored as Number = 0;
    private var lastMs as Number = 0;
    private var maxMs as Number = 0;
    private var running as Boolean = false;

    function open() as Void {
        results.add("anterior: " + lastStep());
        report.replace(results);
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
        timer.start(method(:step), STORAGE_TICK_MS, true);
    }

    function close() as Void {
        timer.stop();
    }

    function step() as Void {
        if (phase == 0) {
            valueStep();
        } else if (phase == 1) {
            fillStep();
        } else if (phase == 2) {
            cleanStep();
        }

        refresh();
    }

    private function valueStep() as Void {
        var size = STORAGE_VALUE_SIZES[index];
        index++;
        if (size * STORAGE_HEAP_FACTOR > System.getSystemStats().freeMemory) {
            results.add(size + " pulou (RAM)");
        } else {
            storeSingleValue(size);
        }

        if (index >= STORAGE_VALUE_SIZES.size()) {
            enter(1);
        }
    }

    private function storeSingleValue(size as Number) as Void {
        markStep("v" + size);

        var outcome = timedStore("v", new [size]b);
        results.add(size + " " + outcome + " " + lastMs + "ms");
        Application.Storage.deleteValue("v");
    }

    private function fillStep() as Void {
        markStep("c" + stored);
        var outcome = timedStore("c" + stored, chunk);
        if (outcome.equals("ok")) {
            stored++;
        } else {
            results.add(outcome);
        }

        if (!outcome.equals("ok") || stored * STORAGE_CHUNK_BYTES >= STORAGE_CAP_BYTES) {
            results.add("total " + stored + "x" + STORAGE_CHUNK_BYTES);
            enter(2);
        }
    }

    private function cleanStep() as Void {
        Application.Storage.deleteValue("c" + index);
        index++;
        if (index > stored) {
            markStep("fim ok");
            enter(3);
            timer.stop();
        }
    }

    private function enter(next as Number) as Void {
        phase = next;
        index = 0;
    }

    private function timedStore(key as String, value as Object) as String {
        var before = System.getTimer();
        var outcome = tryStore(key, value);
        lastMs = System.getTimer() - before;
        maxMs = lastMs > maxMs ? lastMs : maxMs;
        return outcome;
    }

    private function tryStore(key as String, value as Object) as String {
        try {
            Application.Storage.setValue(key, value as Application.Storage.ValueType);
        } catch (ex instanceof Lang.StorageFullException) {
            return "CHEIO";
        } catch (ex) {
            return describe(ex);
        }

        return "ok";
    }

    private function describe(ex as Lang.Exception) as String {
        var message = ex.getErrorMessage();
        var shortMessage = message == null ? null : message.substring(0, STORAGE_MESSAGE_LENGTH);
        return shortMessage == null ? "erro" : shortMessage;
    }

    private function refresh() as Void {
        var head =
            [
                STORAGE_PHASE_NAMES[phase] + " " + stored + "x" + STORAGE_CHUNK_BYTES,
                "escrita " + lastMs + " ms, max " + maxMs,
            ] as Array<String>;
        report.replace(head.addAll(results));
    }

    private function lastStep() as String {
        var step = Application.Storage.getValue("probeStep") as String?;
        return step == null ? "nenhum" : step;
    }

    private function markStep(step as String) as Void {
        Application.Storage.setValue("probeStep", step);
    }
}
