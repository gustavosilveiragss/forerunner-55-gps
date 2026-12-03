import Toybox.Graphics;

// Posições verticais das telas, em pixels, na tela redonda de 208 px. Os testes de LayoutTest conferem o encaixe.
module RideLayout {
    const ARROW_CENTER_Y = 62;
    const ARROW_SCALE = 44;
    const DISTANCE_Y = 128;
    const ACTION_Y = 166;
    const STREET_MAX_WIDTH = 132;
    const TITLE_Y = 80;
    const SUBTITLE_Y = 130;
    const DISTANCE_FONT = Graphics.FONT_LARGE;
    const ACTION_FONT = Graphics.FONT_XTINY;
    const TITLE_FONT = Graphics.FONT_LARGE;
    const SUBTITLE_FONT = Graphics.FONT_SMALL;
}

module PrepareLayout {
    const LABEL_Y = 70;
    const VALUE_Y = 110;
    const HINT_Y = 150;
    const BACK_HINT_Y = 180;
    const LABEL_FONT = Graphics.FONT_SMALL;
    const VALUE_FONT = Graphics.FONT_LARGE;
    const HINT_FONT = Graphics.FONT_XTINY;
}

// O ciclista fica abaixo do centro para sobrar tela à frente. Os textos do mapa ficam fora do desenho da rota.
module MapLayout {
    const CENTER_X = 104;
    const CENTER_Y = 116;
    const NORTH_RING = 88;
    const TOP_TEXT_Y = 40;
    const BAR_LABEL_Y = 158;
    const BAR_Y = 176;
    const BAR_TICK = 4;
    const MARKER_RADIUS = 5;
    const AHEAD_PEN = 4;
    const DONE_PEN = 3;
    const RETURN_PEN = 2;
    const SCREEN_SIZE = 208;
    // O recorte das linhas deixa uma margem fora da tela, para a ponta não aparecer cortada na borda.
    const CLIP_MIN = -20.0f;
    const CLIP_MAX = 228.0f;
    // Fora da linha por mais que isso o mapa mostra o caminho de volta.
    const RETURN_LINE_METERS = 40.0f;
    const TEXT_FONT = Graphics.FONT_XTINY;
    // O FR55 só tem oito cores (preto, branco, azul, ciano, verde, vermelho, magenta e amarelo) e nenhum cinza: a parte
    // já pedalada da rota vai em ciano, a que falta em azul.
    const COLOR_AHEAD = 0x0000ff;
    const COLOR_DONE = 0x00ffff;
    const COLOR_RETURN = 0xff0000;
    const COLOR_START = 0x00ff00;
    const COLOR_END = 0x000000;
    const COLOR_NEXT = 0xff00ff;
    const WINDOW_REACH_BARS = 4;
    const MAX_SEGMENTS_EACH_SIDE = 200;
}

// Quatro células em grade: hora e tempo em cima, distância feita e que falta embaixo.
module PanelLayout {
    const LEFT_X = 54;
    const RIGHT_X = 154;
    const TOP_LABEL_Y = 52;
    const BOTTOM_LABEL_Y = 118;
    const VALUE_OFFSET_Y = 26;
    const LABEL_FONT = Graphics.FONT_XTINY;
    const VALUE_FONT = Graphics.FONT_SMALL;
}
