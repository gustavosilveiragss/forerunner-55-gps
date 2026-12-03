import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Test;

(:test)
module LayoutSupport {
    const SCREEN_SIZE = 208;
    const SAFE_RADIUS = 100;

    function testDc() as Graphics.Dc {
        var buffer = new Graphics.BufferedBitmap({ :width => SCREEN_SIZE, :height => SCREEN_SIZE });
        return buffer.getDc();
    }

    // O texto cabe se os quatro cantos da sua caixa ficam dentro do círculo da tela, com folga.
    function fitsAt(
        dc as Graphics.Dc,
        text as String,
        font as Graphics.FontType,
        centerX as Number,
        centerY as Number
    ) as Boolean {
        var size = dc.getTextDimensions(text, font);
        var farthestX = (centerX - SCREEN_SIZE / 2).abs() + size[0] / 2;
        var farthestY = (centerY - SCREEN_SIZE / 2).abs() + size[1] / 2;
        return farthestX * farthestX + farthestY * farthestY <= SAFE_RADIUS * SAFE_RADIUS;
    }

    function fitsTheRoundScreen(
        dc as Graphics.Dc,
        text as String,
        font as Graphics.FontType,
        centerY as Number
    ) as Boolean {
        return fitsAt(dc, text, font, SCREEN_SIZE / 2, centerY);
    }

    function allFitAt(
        dc as Graphics.Dc,
        texts as Array<String>,
        font as Graphics.FontType,
        centerX as Number,
        centerY as Number
    ) as Boolean {
        for (var index = 0; index < texts.size(); index++) {
            if (!fitsAt(dc, texts[index], font, centerX, centerY)) {
                System.println("não cabe: " + texts[index] + " em x=" + centerX + " y=" + centerY);
                return false;
            }
        }

        return true;
    }

    // Duas células lado a lado não podem se tocar, mesmo com o texto mais largo de cada uma.
    function columnsDoNotOverlap(
        dc as Graphics.Dc,
        leftText as String,
        rightText as String,
        font as Graphics.FontType
    ) as Boolean {
        var leftEdge = PanelLayout.LEFT_X + dc.getTextDimensions(leftText, font)[0] / 2;
        var rightEdge = PanelLayout.RIGHT_X - dc.getTextDimensions(rightText, font)[0] / 2;
        return leftEdge < rightEdge;
    }

    function allFit(
        dc as Graphics.Dc,
        texts as Array<String>,
        font as Graphics.FontType,
        centerY as Number
    ) as Boolean {
        for (var index = 0; index < texts.size(); index++) {
            if (!fitsTheRoundScreen(dc, texts[index], font, centerY)) {
                System.println("não cabe: " + texts[index] + " em y=" + centerY);
                return false;
            }
        }

        return true;
    }

    // Cada linha é [centroY, altura]. Uma linha só pode começar depois de a anterior acabar.
    function rowsDoNotOverlap(rows as Array<Array<Number> >) as Boolean {
        for (var index = 1; index < rows.size(); index++) {
            var previousBottom = rows[index - 1][0] + rows[index - 1][1] / 2;
            var top = rows[index][0] - rows[index][1] / 2;
            if (top < previousBottom) {
                return false;
            }
        }

        return true;
    }

    function height(dc as Graphics.Dc, font as Graphics.FontType) as Number {
        return dc.getTextDimensions("Ag", font)[1];
    }
}

(:test)
function rideTextsFitTheRoundScreen(logger as Test.Logger) as Boolean {
    var allFit = true;
    for (var language = 0; language < Locale.COUNT; language++) {
        Locale.current = language;
        allFit = LayoutChecks.rideTexts() && allFit;
    }

    Locale.current = Locale.ENGLISH;
    return allFit;
}

(:test)
function rideRowsDoNotOverlap(logger as Test.Logger) as Boolean {
    var canvas = LayoutSupport.testDc();
    var arrowBottom = RideLayout.ARROW_CENTER_Y + RideLayout.ARROW_SCALE;
    var guidance =
        [
            [arrowBottom, 0],
            [RideLayout.DISTANCE_Y, LayoutSupport.height(canvas, RideLayout.DISTANCE_FONT)],
            [RideLayout.ACTION_Y, LayoutSupport.height(canvas, RideLayout.ACTION_FONT)],
        ] as Array<Array<Number> >;
    var message =
        [
            [RideLayout.TITLE_Y, LayoutSupport.height(canvas, RideLayout.TITLE_FONT)],
            [RideLayout.SUBTITLE_Y, LayoutSupport.height(canvas, RideLayout.SUBTITLE_FONT)],
        ] as Array<Array<Number> >;

    return LayoutSupport.rowsDoNotOverlap(guidance) && LayoutSupport.rowsDoNotOverlap(message);
}

(:test)
function prepareTextsFitAndDoNotOverlap(logger as Test.Logger) as Boolean {
    var allFit = true;
    for (var language = 0; language < Locale.COUNT; language++) {
        Locale.current = language;
        allFit = LayoutChecks.prepareTexts() && allFit;
    }

    Locale.current = Locale.ENGLISH;
    return allFit;
}

(:test)
function panelTextsFitAndDoNotOverlap(logger as Test.Logger) as Boolean {
    var allFit = true;
    for (var language = 0; language < Locale.COUNT; language++) {
        Locale.current = language;
        allFit = LayoutChecks.panelTexts() && allFit;
    }

    Locale.current = Locale.ENGLISH;
    return allFit;
}

(:test)
function aLongStreetNameIsFittedToTheRoundScreen(logger as Test.Logger) as Boolean {
    var canvas = LayoutSupport.testDc();
    var widest = "WWWWWWWWWWWWWWWWWWWWWWWW";
    var fitted = TextFit.fit(canvas, widest, RideLayout.ACTION_FONT, RideLayout.STREET_MAX_WIDTH);
    var short = TextFit.fit(canvas, "Rua A", RideLayout.ACTION_FONT, RideLayout.STREET_MAX_WIDTH);

    return (
        fitted.length() > 0 &&
        fitted.length() < widest.length() &&
        LayoutSupport.fitsTheRoundScreen(canvas, fitted, RideLayout.ACTION_FONT, RideLayout.ACTION_Y) &&
        short.equals("Rua A")
    );
}

(:test)
module LayoutChecks {
    function rideTexts() as Boolean {
        var canvas = LayoutSupport.testDc();
        var titles =
            [
                Text.load(Rez.Strings.RideOffRoute),
                Text.load(Rez.Strings.RideArrived),
                Text.load(Rez.Strings.RideNoGps),
                Text.load(Rez.Strings.RidePaused),
            ] as Array<String>;
        var subtitles = [Text.load(Rez.Strings.RidePausedHint), "995 m"] as Array<String>;

        return (
            LayoutSupport.allFit(canvas, ActionText.all(), RideLayout.ACTION_FONT, RideLayout.ACTION_Y) &&
            LayoutSupport.allFit(
                canvas,
                [
                    Text.load(Rez.Strings.RideBackHint),
                    Text.load(Rez.Strings.RideArrivedHint),
                    Text.load(Rez.Strings.RideOffNearby) + " 150 m",
                ] as Array<String>,
                RideLayout.ACTION_FONT,
                RideLayout.ACTION_Y
            ) &&
            LayoutSupport.allFit(
                canvas,
                ["995 m", "100,0 km", "5 m"] as Array<String>,
                RideLayout.DISTANCE_FONT,
                RideLayout.DISTANCE_Y
            ) &&
            LayoutSupport.allFit(canvas, titles, RideLayout.TITLE_FONT, RideLayout.TITLE_Y) &&
            LayoutSupport.allFit(canvas, subtitles, RideLayout.SUBTITLE_FONT, RideLayout.SUBTITLE_Y)
        );
    }

    function prepareTexts() as Boolean {
        var canvas = LayoutSupport.testDc();
        var labels =
            [
                Text.load(Rez.Strings.PrepareLoading),
                Text.load(Rez.Strings.PrepareInvalid),
                Text.load(Rez.Strings.PrepareSearching),
                Text.load(Rez.Strings.PrepareLocating),
                Text.load(Rez.Strings.PrepareFar),
                Text.load(Rez.Strings.PrepareReady),
            ] as Array<String>;
        var values =
            [
                Text.load(Rez.Strings.PrepareStart),
                Text.format(Rez.Strings.PrepareSeconds, [888] as Array<Number>),
                "100,0 km",
            ] as Array<String>;
        var hints =
            [
                Text.load(Rez.Strings.PrepareStartHint),
                Text.load(Rez.Strings.PrepareResume) + " 100,0 km",
                Text.load(Rez.Strings.PrepareFarHint),
                Text.load(Rez.Strings.PrepareBackHint),
                Text.load(Rez.Strings.HintWait),
                Text.load(Rez.Strings.HintWeak),
                Text.load(Rez.Strings.HintNone),
            ] as Array<String>;
        var rows =
            [
                [PrepareLayout.LABEL_Y, LayoutSupport.height(canvas, PrepareLayout.LABEL_FONT)],
                [PrepareLayout.VALUE_Y, LayoutSupport.height(canvas, PrepareLayout.VALUE_FONT)],
                [PrepareLayout.HINT_Y, LayoutSupport.height(canvas, PrepareLayout.HINT_FONT)],
                [PrepareLayout.BACK_HINT_Y, LayoutSupport.height(canvas, PrepareLayout.HINT_FONT)],
            ] as Array<Array<Number> >;

        return (
            LayoutSupport.allFit(canvas, labels, PrepareLayout.LABEL_FONT, PrepareLayout.LABEL_Y) &&
            LayoutSupport.allFit(canvas, values, PrepareLayout.VALUE_FONT, PrepareLayout.VALUE_Y) &&
            LayoutSupport.allFit(canvas, hints, PrepareLayout.HINT_FONT, PrepareLayout.HINT_Y) &&
            LayoutSupport.allFit(
                canvas,
                [Text.load(Rez.Strings.PrepareBackHint)] as Array<String>,
                PrepareLayout.HINT_FONT,
                PrepareLayout.BACK_HINT_Y
            ) &&
            LayoutSupport.rowsDoNotOverlap(rows)
        );
    }

    function panelTexts() as Boolean {
        var canvas = LayoutSupport.testDc();
        var labels =
            [
                Text.load(Rez.Strings.PanelClock),
                Text.load(Rez.Strings.PanelElapsed),
                Text.load(Rez.Strings.PanelDone),
                Text.load(Rez.Strings.PanelRemaining),
            ] as Array<String>;
        var clock = ["23:59"] as Array<String>;
        var elapsed = ["10:59:59"] as Array<String>;

        var distances = ["100 km", "9,9 km", "850 m"] as Array<String>;

        var topValueY = PanelLayout.TOP_LABEL_Y + PanelLayout.VALUE_OFFSET_Y;
        var bottomValueY = PanelLayout.BOTTOM_LABEL_Y + PanelLayout.VALUE_OFFSET_Y;
        var labelHeight = LayoutSupport.height(canvas, PanelLayout.LABEL_FONT);
        var valueHeight = LayoutSupport.height(canvas, PanelLayout.VALUE_FONT);
        var rows =
            [
                [PanelLayout.TOP_LABEL_Y, labelHeight],
                [topValueY, valueHeight],
                [PanelLayout.BOTTOM_LABEL_Y, labelHeight],
                [bottomValueY, valueHeight],
            ] as Array<Array<Number> >;

        return (
            LayoutSupport.allFitAt(
                canvas,
                labels,
                PanelLayout.LABEL_FONT,
                PanelLayout.LEFT_X,
                PanelLayout.TOP_LABEL_Y
            ) &&
            LayoutSupport.allFitAt(
                canvas,
                labels,
                PanelLayout.LABEL_FONT,
                PanelLayout.RIGHT_X,
                PanelLayout.TOP_LABEL_Y
            ) &&
            LayoutSupport.allFitAt(canvas, clock, PanelLayout.VALUE_FONT, PanelLayout.LEFT_X, topValueY) &&
            LayoutSupport.allFitAt(canvas, elapsed, PanelLayout.VALUE_FONT, PanelLayout.RIGHT_X, topValueY) &&
            LayoutSupport.allFitAt(canvas, distances, PanelLayout.VALUE_FONT, PanelLayout.LEFT_X, bottomValueY) &&
            LayoutSupport.allFitAt(canvas, distances, PanelLayout.VALUE_FONT, PanelLayout.RIGHT_X, bottomValueY) &&
            LayoutSupport.rowsDoNotOverlap(rows) &&
            LayoutSupport.columnsDoNotOverlap(canvas, "100 km", "9,9 km", PanelLayout.VALUE_FONT) &&
            LayoutSupport.columnsDoNotOverlap(canvas, "23:59", "10:59:59", PanelLayout.VALUE_FONT)
        );
    }
}
