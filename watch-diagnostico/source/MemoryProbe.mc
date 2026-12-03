import Toybox.Lang;
import Toybox.System;

const MEMORY_PROBE_SAMPLE_COUNT = 400;
const MEMORY_PROBE_FREE_FRACTION = 3;

module MemoryProbe {
    function run(report as Report) as Void {
        var stats = System.getSystemStats();
        report.add("total " + stats.totalMemory);
        report.add("usado " + stats.usedMemory);
        report.add("livre " + stats.freeMemory);

        var perNumber = numberArrayCost(MEMORY_PROBE_SAMPLE_COUNT) / MEMORY_PROBE_SAMPLE_COUNT;
        report.add("Array<Number> " + perNumber + " B/item");

        var count = stats.freeMemory / MEMORY_PROBE_FREE_FRACTION / (perNumber < 1 ? 1 : perNumber);
        var measured = numberArrayCost(count);
        report.add(count + " itens: " + measured + " B");

        var bytes = stats.freeMemory / MEMORY_PROBE_FREE_FRACTION;
        report.add("ByteArray " + bytes + ": " + byteArrayCost(bytes) + " B");
    }

    function numberArrayCost(count as Number) as Number {
        var before = System.getSystemStats().usedMemory;
        var values = new Array<Number>[count];
        for (var i = 0; i < count; i++) {
            values[i] = i * 1000;
        }

        return System.getSystemStats().usedMemory - before;
    }

    function byteArrayCost(size as Number) as Number {
        var before = System.getSystemStats().usedMemory;
        var bytes = new [size]b;
        return System.getSystemStats().usedMemory - before + bytes.size() - size;
    }
}
