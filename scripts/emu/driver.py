#!/usr/bin/env python3
"""Emulador do Bike GPS. Roda dentro do toolbox ciq-u: sobe um Xvfb, o simulador do Connect IQ e o app de emulação,
aperta os botões do relógio por XTest, lê o diário que o app imprime e fotografa a tela do relógio.
Uso: driver.py <emu.prg> <pasta-de-saida> <vaga 1..9>"""
import ctypes
import os
import re
import signal
import subprocess
import sys
import threading
import time

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import xwd2png  # noqa: E402

DISPLAY = ":77"
SCREEN_SIZE = "900x700x24"
# A tela redonda de 208 px dentro da janela do simulador.
FACE_BOX = (95, 183, 208, 208)
FACE_ZOOM = 3
# Os botões desenhados na janela do simulador. Clicar neles é o que funciona sem gerenciador de janelas.
BUTTONS = {"START": (341, 196), "BACK": (344, 365), "UP": (30, 290), "DOWN": (46, 370)}


class Keyboard:
    def __init__(self):
        self.x11 = ctypes.CDLL("libX11.so.6")
        self.xtst = ctypes.CDLL("libXtst.so.6")
        self.x11.XOpenDisplay.restype = ctypes.c_void_p
        self.x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
        self.x11.XStringToKeysym.restype = ctypes.c_ulong
        self.x11.XKeysymToKeycode.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
        self.x11.XFlush.argtypes = [ctypes.c_void_p]
        self.xtst.XTestFakeKeyEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint, ctypes.c_int, ctypes.c_ulong]
        self.xtst.XTestFakeButtonEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint, ctypes.c_int, ctypes.c_ulong]
        self.xtst.XTestFakeMotionEvent.argtypes = [
            ctypes.c_void_p,
            ctypes.c_int,
            ctypes.c_int,
            ctypes.c_int,
            ctypes.c_ulong,
        ]
        self.display = self.x11.XOpenDisplay(DISPLAY.encode())
        if not self.display:
            raise SystemExit("nao abriu o display " + DISPLAY)

    def focus_window(self):
        self.xtst.XTestFakeMotionEvent(self.display, 0, 200, 300, 0)
        self.x11.XFlush(self.display)

    def click(self, x, y):
        self.xtst.XTestFakeMotionEvent(self.display, 0, x, y, 0)
        self.xtst.XTestFakeButtonEvent(self.display, 1, 1, 0)
        self.x11.XFlush(self.display)
        time.sleep(0.1)
        self.xtst.XTestFakeButtonEvent(self.display, 1, 0, 0)
        self.x11.XFlush(self.display)

    def press(self, name):
        x, y = BUTTONS[name]
        self.click(x, y)


class Emulator:
    def __init__(self, prg, out_dir):
        self.prg = prg
        self.out_dir = out_dir
        self.sdk = open(os.path.expanduser("~/.Garmin/ConnectIQ/current-sdk.cfg")).read().strip()
        self.fb_dir = os.path.join(out_dir, "fb")
        self.processes = []
        self.lines = []
        self.started = time.monotonic()
        self.shots = []
        self.keyboard = None

    def now(self):
        return time.monotonic() - self.started

    def start(self):
        busy = subprocess.run(["pgrep", "-x", "simulator"], capture_output=True, check=False)
        if busy.returncode == 0:
            raise SystemExit("ja ha um simulador aberto: feche-o antes de emular")
        os.makedirs(self.fb_dir, exist_ok=True)
        self.spawn(["Xvfb", DISPLAY, "-screen", "0", SCREEN_SIZE, "-fbdir", self.fb_dir])
        time.sleep(2)
        env = dict(os.environ, DISPLAY=DISPLAY, LIBGL_ALWAYS_SOFTWARE="1", GDK_BACKEND="x11")
        self.spawn([self.sdk + "/bin/connectiq"], env)
        time.sleep(10)
        app = self.spawn([self.sdk + "/bin/monkeydo", self.prg, "fr55"], env, capture=True)
        threading.Thread(target=self.read_lines, args=(app,), daemon=True).start()
        self.keyboard = Keyboard()

    def spawn(self, command, env=None, capture=False):
        out = subprocess.PIPE if capture else subprocess.DEVNULL
        process = subprocess.Popen(
            command, env=env, stdout=out, stderr=subprocess.STDOUT, text=True, start_new_session=True
        )
        self.processes.append(process)
        return process

    def read_lines(self, process):
        for line in process.stdout:
            self.lines.append((self.now(), line.rstrip("\n")))

    # Cada processo sobe no seu grupo, então só o que este driver abriu é derrubado. Um simulador aberto por outra
    # pessoa na mesma máquina não é tocado.
    def stop(self):
        for process in reversed(self.processes):
            try:
                os.killpg(process.pid, signal.SIGTERM)
            except ProcessLookupError:
                pass

    def wait_for(self, pattern, timeout, since=0):
        """Espera uma linha do diário que case com o padrão. Devolve (instante, linha) ou None."""
        regex = re.compile(pattern)
        deadline = time.monotonic() + timeout
        while True:
            for stamp, line in list(self.lines):
                if stamp >= since and regex.search(line):
                    return stamp, line
            if time.monotonic() >= deadline:
                return None
            time.sleep(0.25)

    def count(self, pattern, since=0):
        regex = re.compile(pattern)
        return sum(1 for stamp, line in list(self.lines) if stamp >= since and regex.search(line))

    def press(self, name, count=1):
        for _ in range(count):
            self.keyboard.press(name)
            time.sleep(0.6)

    def shot(self, name):
        path = os.path.join(self.out_dir, name + ".png")
        raw = os.path.join(self.out_dir, name + ".xwd")
        with open(os.path.join(self.fb_dir, "Xvfb_screen0"), "rb") as source, open(raw, "wb") as target:
            target.write(source.read())
        frame_width, frame_height, rows = xwd2png.read_xwd(raw)
        xwd2png.write_png(os.path.join(self.out_dir, name + "-janela.png"), frame_width, frame_height, rows)
        left, top, box_width, box_height = FACE_BOX
        face = [row[left * 3 : (left + box_width) * 3] for row in rows[top : top + box_height]]
        zoomed = []
        for face_row in face:
            wide = b"".join(face_row[i : i + 3] * FACE_ZOOM for i in range(0, len(face_row), 3))
            zoomed.extend([wide] * FACE_ZOOM)
        xwd2png.write_png(path, box_width * FACE_ZOOM, box_height * FACE_ZOOM, zoomed)
        os.remove(raw)
        self.shots.append((self.now(), name))
        return path

    def dump_log(self):
        with open(os.path.join(self.out_dir, "diario.txt"), "w") as handle:
            for stamp, line in self.lines:
                handle.write("%7.1f  %s\n" % (stamp, line))


# O que cada roteiro prova. hold: segundos esperando na largada depois de pronto. ride: segundos de pedalada.
# expect: padrões que precisam aparecer no diário durante a pedalada. forbid: padrões que não podem aparecer.
# never_ready: segundos de espera sem largada. min_ready: a largada não abre antes disso (a primeira posição do roteiro
# só chega depois). from_percent: onde na rota o ciclista larga (0 é o início). route_meters: faixa da distância até a
# linha quando o preparo libera. Roteiros 1 a 5 abrem as vagas 1 a 5 e os 6 a 9 as vagas 1 a 4, de outro conjunto.
LOST = r"state \d+>1"
SCENARIOS = {
    1: {"hold": 2, "ride": 50, "min_ready": 14, "expect": [r"alert kind=1", r"alert kind=2"]},
    2: {"hold": 25, "ride": 45, "expect": [r"alert kind=1", r"alert kind=2"]},
    3: {"hold": 2, "ride": 75, "expect": [r"nofix n=1", r"state 3>0"]},
    4: {"hold": 2, "ride": 85, "expect": [r"drift on", r"drift off"], "forbid": [LOST]},
    5: {"never_ready": 75},
    6: {
        "hold": 2,
        "ride": 90,
        "from_percent": 80,
        "expect": [r"alert kind=1"],
        "forbid": [LOST, r"drift on"],
        "map_after": r"alert kind=1",
        "panel": True,
    },
    7: {
        "hold": 2,
        "ride": 90,
        "from_percent": 80,
        "route_meters": (60, 80),
        "expect": [r"drift on", r"drift off", r"alert kind=1"],
        "forbid": [LOST],
        "map_after": r"drift on",
    },
    8: {"hold": 2, "ride": 85, "expect": [r"state 0>1", r"state 1>0"], "map_after": r"state 0>1"},
    10: {"settings": True, "hold": 2, "ride": 45, "min_ready": 14, "slot": 1, "expect": [r"ride start activity=2"]},
    9: {
        "hold": 2,
        "ride": 85,
        "ready_status": 1,
        "from_percent": 40,
        "route_meters": (450, 550),
        "expect": [r"state -1>1", r"state 1>0"],
        "map_at_start": True,
    },
}
SLOTS_PER_SET = 5
READY_TIMEOUT = 60
LIST_TO_PREPARE_TIMEOUT = 15
# O preparo vazado só escreve no diário quando o ciclista passa de 100 m da largada, o que leva uns 20 s de pedalada.
MIN_RIDE_SECONDS = 40
FROM_TOLERANCE_METERS = 120
# O ruído do GPS mexe uns metros entre o aviso de pronto e o START.
START_DRIFT_METERS = 10
NO_SIGNAL_HINT = r"gps wait s=\d+ .*hint=2"


class Report:
    def __init__(self):
        self.results = []

    def check(self, name, passed, detail=""):
        self.results.append((name, passed, detail))
        print("%s  %s%s" % ("PASSOU" if passed else "FALHOU", name, "  (" + detail + ")" if detail else ""))
        sys.stdout.flush()

    def failed(self):
        return any(not passed for _, passed, _ in self.results)


def number_after(label, line):
    found = re.search(label + r"=(\d+)", line)
    return int(found.group(1)) if found else None


def open_slot(emulator, slot, report):
    emulator.wait_for(r"app start", 30)
    time.sleep(2)
    emulator.shot("00-lista")
    emulator.press("DOWN", slot - 1)
    emulator.press("START")
    opened = emulator.wait_for(r"prep open slot=%d" % slot, LIST_TO_PREPARE_TIMEOUT)
    report.check("abre a vaga %d pelo botão START" % slot, opened is not None)
    return opened[0] if opened else None


def prepare_phase(emulator, scenario, opened_at, report):
    """Devolve de onde na rota a largada liberou (metros), ou None se não liberou."""
    time.sleep(1)
    emulator.shot("01-preparo-1s")
    if "never_ready" in scenario:
        no_signal_phase(emulator, scenario["never_ready"], opened_at, report)
        return None
    time.sleep(4)
    emulator.shot("02-preparo-5s")
    ready_pattern = r"prep status=%d" % scenario.get("ready_status", 2)
    ready = emulator.wait_for(ready_pattern, READY_TIMEOUT, since=opened_at)
    report.check("a largada abre sozinha em até %d s" % READY_TIMEOUT, ready is not None)
    if ready is None:
        return None
    waited = ready[0] - opened_at
    report.check("a largada não abre antes da primeira posição", waited >= scenario.get("min_ready", 0), "%.0f s" % waited)
    check_start_point(emulator, scenario, ready[1], report)
    marker = emulator.now()
    emulator.shot("03-pronto")
    time.sleep(scenario["hold"])
    lost = emulator.wait_for(r"prep status=0", 0.5, since=marker)
    report.check("o pronto não volta a 'buscando' enquanto espera", lost is None, "sinal fraco de 7 s tolerado")
    emulator.shot("04-pronto-depois-da-espera")
    return number_after("from", ready[1])


def check_start_point(emulator, scenario, ready_line, report):
    decoded = emulator.wait_for(r"prep decoded", 1)
    meters = number_after("meters", decoded[1]) if decoded else None
    started_from = number_after("from", ready_line)
    expected = (meters or 0) * scenario.get("from_percent", 0) // 100
    detail = "largou em %s m, esperado %s m" % (started_from, expected)
    close = started_from is not None and abs(started_from - expected) <= FROM_TOLERANCE_METERS
    report.check("a largada acha o ponto certo da rota", close, detail)
    if "route_meters" in scenario:
        low, high = scenario["route_meters"]
        away = number_after("route", ready_line)
        report.check("a largada vê a distância até a linha", away is not None and low <= away <= high, "%s m" % away)


def no_signal_phase(emulator, seconds, opened_at, report):
    time.sleep(max(0, seconds - (emulator.now() - opened_at)))
    emulator.shot("02-preparo-sem-sinal")
    ready = emulator.wait_for(r"prep status=2", 0.5, since=opened_at)
    report.check("sem posição por %d s não libera a largada" % seconds, ready is None)
    hinted = emulator.wait_for(NO_SIGNAL_HINT, 0.5, since=opened_at)
    report.check("a tela passa a dizer 'Sem sinal' depois de 60 s", hinted is not None)


def ride_phase(emulator, scenario, ready_from, report):
    emulator.press("START")
    started = emulator.wait_for(r"ride start", 10)
    report.check("START abre a pedalada", started is not None)
    if started is None:
        return
    marker = started[0]
    started_from = number_after("from", started[1])
    near_ready = started_from is not None and ready_from is not None and abs(started_from - ready_from) <= START_DRIFT_METERS
    report.check("a pedalada larga de onde o preparo achou", near_ready, "%s m e %s m" % (ready_from, started_from))
    time.sleep(3)
    emulator.shot("10-pedalada-3s")
    if scenario.get("panel"):
        panel_phase(emulator)
    if scenario.get("map_at_start"):
        map_phase(emulator, marker, report, "inicio")
    seen = watch_patterns(emulator, scenario, marker, report)
    for pattern in scenario["expect"]:
        report.check("diário registra '%s'" % pattern, pattern in seen)
    time.sleep(max(0, MIN_RIDE_SECONDS - (emulator.now() - marker)))
    for pattern in scenario.get("forbid", []):
        report.check("diário não registra '%s'" % pattern, emulator.count(pattern, since=marker) == 0)
    leaked = emulator.count(r"\d+ prep ", since=marker)
    report.check("o preparo não segue vivo durante a pedalada", leaked == 0, "%d linhas" % leaked)
    errors = [line for _, line in emulator.lines if " error " in line]
    report.check("nenhuma linha de erro no diário", not errors, errors[0] if errors else "")


SETTINGS_INDEX = 13
SETTINGS_PAUSE = 1.5


def settings_phase(emulator, report):
    """Configurações: escolhe caminhada e português, confere o diário e fotografa os menus. Volta ao topo da lista."""
    emulator.wait_for(r"app start", 30)
    time.sleep(2)
    emulator.press("DOWN", SETTINGS_INDEX)
    emulator.press("START")
    time.sleep(SETTINGS_PAUSE)
    emulator.shot("20-configuracoes")
    emulator.press("START")
    time.sleep(SETTINGS_PAUSE)
    emulator.shot("21-atividade")
    emulator.press("DOWN", 2)
    emulator.press("START")
    time.sleep(SETTINGS_PAUSE)
    report.check("escolher a atividade vai ao diário", emulator.count(r"settings activity=2") == 1)
    emulator.press("DOWN")
    emulator.press("START")
    time.sleep(SETTINGS_PAUSE)
    emulator.shot("22-idioma")
    emulator.press("DOWN")
    emulator.press("START")
    time.sleep(SETTINGS_PAUSE)
    report.check("escolher o idioma vai ao diário", emulator.count(r"settings language=1") == 1)
    emulator.shot("23-configuracoes-pt")
    emulator.press("BACK")
    time.sleep(SETTINGS_PAUSE)
    emulator.shot("24-lista-pt")
    emulator.press("UP", SETTINGS_INDEX)


def panel_phase(emulator):
    """UP abre o painel (hora, tempo, km feitos e que faltam). Ele fecha sozinho depois de uns segundos."""
    emulator.press("UP")
    time.sleep(1.5)
    emulator.shot("12-painel")
    time.sleep(5)


def map_phase(emulator, marker, report, name):
    """DOWN abre o mapa da rota, duas fotos (a segunda depois de uns segundos de movimento), DOWN fecha."""
    before = emulator.count(r"map open", since=marker)
    emulator.press("DOWN")
    time.sleep(1)
    report.check("DOWN abre o mapa da rota (%s)" % name, emulator.count(r"map open", since=marker) == before + 1)
    time.sleep(1.5)
    emulator.shot("13-mapa-%s-a" % name)
    time.sleep(6)
    emulator.shot("14-mapa-%s-b" % name)
    before = emulator.count(r"map close", since=marker)
    emulator.press("DOWN")
    time.sleep(1)
    report.check("DOWN fecha o mapa e volta à pedalada (%s)" % name, emulator.count(r"map close", since=marker) == before + 1)


def watch_patterns(emulator, scenario, marker, report):
    deadline = time.monotonic() + scenario["ride"]
    seen = set()
    mapped = False
    while time.monotonic() < deadline and len(seen) < len(scenario["expect"]):
        for pattern in scenario["expect"]:
            if pattern not in seen and emulator.wait_for(pattern, 0.2, since=marker):
                seen.add(pattern)
                time.sleep(0.8)
                emulator.shot("11-" + re.sub(r"[^a-z0-9]+", "-", pattern.lower()).strip("-"))
                if pattern == scenario.get("map_after") and not mapped:
                    mapped = True
                    map_phase(emulator, marker, report, "durante")
        time.sleep(0.5)
    return seen


def end_phase(emulator, report):
    # Em marcha o BACK não faz nada. Só pausado ele abre o menu de encerrar.
    emulator.press("START")
    paused = emulator.wait_for(r"ride pause", 5)
    report.check("START pausa a pedalada", paused is not None)
    emulator.press("BACK")
    time.sleep(1)
    emulator.shot("20-menu-encerrar")
    emulator.press("DOWN", 2)
    emulator.press("START")
    finished = emulator.wait_for(r"ride finish save=0", 10)
    report.check("encerra descartando e volta à lista", finished is not None)
    time.sleep(1)
    emulator.shot("21-lista-final")


def main():
    prg, out_dir, scenario_id = sys.argv[1], sys.argv[2], int(sys.argv[3])
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(143))
    scenario = SCENARIOS[scenario_id]
    slot = scenario.get("slot", (scenario_id - 1) % SLOTS_PER_SET + 1)
    emulator = Emulator(prg, out_dir)
    report = Report()
    try:
        emulator.start()
        if scenario.get("settings"):
            settings_phase(emulator, report)

        opened_at = open_slot(emulator, slot, report)
        ready_from = prepare_phase(emulator, scenario, opened_at, report) if opened_at is not None else None
        if ready_from is not None:
            ride_phase(emulator, scenario, ready_from, report)
            end_phase(emulator, report)
    finally:
        emulator.dump_log()
        emulator.stop()
    sys.exit(1 if report.failed() else 0)


main()
