import Toybox.Lang;
import Toybox.Test;

(:test)
function takeSeparatesTheOldestLinesInOrderAndConfirmRemovesThem(logger as Test.Logger) as Boolean {
    var buffer = new LogBuffer();
    buffer.add("a");
    buffer.add("bb");
    buffer.add("ccc");

    var taken = buffer.take(100);
    var isInOrder = taken.size() == 3 && taken[0].equals("a") && taken[2].equals("ccc");
    var isKept = buffer.size() == 3;
    buffer.confirm();

    return isInOrder && isKept && buffer.size() == 0;
}

(:test)
function takeStopsBeforeTheLimitButAlwaysTakesTheFirstLine(logger as Test.Logger) as Boolean {
    var buffer = new LogBuffer();
    buffer.add("aaaa");
    buffer.add("bbbb");
    buffer.add("cccc");

    var two = buffer.take(10).size() == 2;
    var tiny = buffer.take(1).size() == 1;

    return two && tiny;
}

(:test)
function releaseKeepsEveryLineForTheNextAttempt(logger as Test.Logger) as Boolean {
    var buffer = new LogBuffer();
    buffer.add("a");
    buffer.add("b");
    buffer.take(100);
    buffer.release();
    buffer.confirm();

    return buffer.size() == 2;
}

(:test)
function confirmKeepsTheLinesWrittenAfterTheTake(logger as Test.Logger) as Boolean {
    var buffer = new LogBuffer();
    buffer.add("a");
    buffer.add("b");
    buffer.take(100);
    buffer.add("c");
    buffer.confirm();

    var rest = buffer.take(100);
    return rest.size() == 1 && rest[0].equals("c");
}

(:test)
function aFullBufferDropsTheOldestLines(logger as Test.Logger) as Boolean {
    var buffer = new LogBuffer();

    for (var index = 0; index < buffer.CAPACITY + 5; index++) {
        buffer.add("l" + index);
    }

    var oldest = buffer.take(100)[0].equals("l5");
    return oldest && buffer.size() == buffer.CAPACITY && buffer.takeDropped() == 5 && buffer.takeDropped() == 0;
}

(:test)
function linesDroppedDuringASendAreNotConfirmedAsSent(logger as Test.Logger) as Boolean {
    var buffer = new LogBuffer();

    for (var index = 0; index < buffer.CAPACITY; index++) {
        buffer.add("l" + index);
    }

    buffer.take(9);
    buffer.add("n1");
    buffer.add("n2");
    buffer.confirm();

    var rest = buffer.take(100);
    return buffer.size() == buffer.CAPACITY - 1 && rest[0].equals("l3");
}

(:test)
function newestKeepsTheLatestLinesInWrittenOrder(logger as Test.Logger) as Boolean {
    var buffer = new LogBuffer();
    buffer.add("a");
    buffer.add("bb");
    buffer.add("ccc");
    buffer.add("dddd");

    var two = buffer.newest(9);
    var one = buffer.newest(1);

    return two.size() == 2 && two[0].equals("ccc") && two[1].equals("dddd") && one.size() == 1 && one[0].equals("dddd");
}

(:test)
function theBufferWorksAfterWrappingAround(logger as Test.Logger) as Boolean {
    var buffer = new LogBuffer();

    for (var index = 0; index < buffer.CAPACITY; index++) {
        buffer.add("x");
    }

    buffer.take(2 * buffer.CAPACITY - 2);
    buffer.confirm();
    buffer.add("y");
    buffer.add("z");

    var taken = buffer.newest(100);
    return taken.size() == 3 && taken[0].equals("x") && taken[1].equals("y") && taken[2].equals("z");
}
