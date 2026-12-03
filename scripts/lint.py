#!/usr/bin/env python3
"""Regras de legibilidade para projeto web e ciq (Rust, TypeScript e Monkey C).
Uso: lint.py [--update] [--baseline=arquivo]

Raizes varridas (as que existirem): core, wasm, ui/src (web) e watch/source, site/src, worker/src (ciq).
Ignora target, node_modules, dist e ui/src/wasm (gerado).
Silenciar uma linha: comentario `// lint: ok <motivo>` na mesma linha ou sozinho na linha de cima. O motivo e obrigatorio.

Regras duras reprovam sempre: arquivo, funcao, aninhamento, parametros, coluna e comentario fora do padrao.
Regras de ratchet comparam a contagem por arquivo com `lint-baseline.txt` (`arquivo|regra|contagem`): subir reprova.
`--update` reescreve o baseline na criacao ou quando nada subiu.
Ratchet: nome-curto, condicao (mais de 3 termos), returns (mais de 6), bloco-longo (mais de 8 linhas seguidas sem
linha em branco), sem-respiro-apos-bloco e sem-respiro-antes-de-bloco.
Unwrap, expect, panic e #[allow] ficam com o clippy (`clippy.toml` e `[workspace.lints]`), nao com este script.
"""
import re
import sys
from collections import Counter
from pathlib import Path

MAX_FUNCTION_LINES = 60
MAX_NESTING = 4
MAX_PARAMS = 6
MAX_FILE_LINES = 500
MAX_COLUMNS = 120
MAX_CONDITION_TERMS = 3
MAX_RETURNS = 6
MAX_BLOCK_LINES = 8
ROOTS = ["core", "wasm", "ui/src", "watch/source", "site/src", "worker/src"]
SUFFIXES = {".rs", ".ts", ".tsx", ".mc"}
SKIP_PARTS = {"target", "node_modules", "dist"}
SKIP_PREFIXES = ("ui/src/wasm/",)
SHORT_NAME_WHITELIST = {"i", "j", "k", "x", "y", "z", "id", "r", "g", "b", "dx", "dy"}
BASELINE_NAME = "lint-baseline.txt"

WAIVER = re.compile(r"//\s*lint:\s*ok\s+\S")
GENERATED = re.compile(r"gerado por|generated", re.IGNORECASE)
PATCH_COMMENT = re.compile(
    r"\b(?i:antes|agora)\s*:|\b(?i:corrige|corrigido|fix|hack|workaround|gambiarra)\b|\b(?:TODO|FIXME)\b")
COMMENT_QUOTED = re.compile(r"\"[^\"]*\"|'[^']*'|`[^`]*`")
COMMENT_PUNCTUATION = re.compile(r";|—|–|\S\s+-\s+\S")
SHORT_NAME = re.compile(r"\b(?:let\s+(?:mut\s+)?|const\s+|var\s+)(?!_)(\w{1,2})\b\s*[=:;]")
CONDITION_START = re.compile(r"\b(?:if|while)\b")
CONTROL_START = re.compile(r"^\s*(?:\}\s*)?(if|else|for|while|loop|match|switch|do)\b")
CONTROL_OPEN = re.compile(r"^\s*(if|for|while|loop|match|switch)\b")
BLOCK_CLOSE = re.compile(r"^\s*\}\s*$")
NOT_STATEMENT = re.compile(r"^\s*(else\b|\}|\)|\]|;|\.|\?|case\b|default\b|#)")
JUMP = re.compile(r"^\s*(return|continue|break)\b.*;\s*$")
LOOSE_CALL = re.compile(r"^\s*[\w:.\->\[\]!]+\s*\(.*\)\s*;\s*$")
DATA_OPEN = re.compile(r"[\[(]\s*$|(?:=|:|\b[A-Z]\w*(?:::\w+)*)\s*\{\s*$|\b(?:const|static|enum|struct)\b.*\{\s*$")
ARM_LINE = re.compile(r"=>[^{]*$")
RUST_FN = re.compile(r"\bfn\s+(\w+)")
TS_FUNCTION = re.compile(r"\bfunction\b\s*\*?\s*(\w*)")
TS_METHOD = re.compile(
    r"^\s*(?:(?:export|default|public|private|protected|static|async|get|set|override)\s+)*(\w+)\s*(?:<.*?>)?\s*\(")
TS_NOT_METHOD = {"if", "for", "while", "switch", "catch", "else", "do", "try", "finally", "with", "return", "new"}
NESTING_HEADER = re.compile(r"\b(if|else|for|while|loop|try|catch|finally)\b|=>|\|\s*$")
RUST_RAW = re.compile(r'r(#*)"')
TS_REGEX = re.compile(r"/(?:[^/\\\n\[]|\\.|\[(?:[^\]\\\n]|\\.)*\])+/[a-z]*")
REGEX_PRECEDER = re.compile(r"(?:^|[(,=:\[!&|?{};]|\breturn)\s*$")
RUST_CHAR = re.compile(r"'(?:\\.[^']*|[^'\\])'")
RATCHET_HINTS = {
    "bloco-longo": f"mais de {MAX_BLOCK_LINES} linhas seguidas sem linha em branco: separe em blocos",
    "sem-respiro-apos-bloco": "sem linha em branco entre blocos: separe o que vem depois do } fechado",
    "sem-respiro-antes-de-bloco": "sem linha em branco entre blocos: separe o if/for/while do statement anterior",
}

problems = []
ratchet_hits = []  # (arquivo relativo, linha, regra)


def report(path, line, rule, message):
    problems.append(f"{path}:{line}: [{rule}] {message}")


def flag(path, line, rule):
    ratchet_hits.append((path, line, rule))


def scan(text, rust):
    """Separa codigo e comentarios. Strings viram "" e comentarios saem do codigo, mantendo as quebras de linha."""
    code, comments = [], []
    i, n = 0, len(text)
    while i < n:
        c = text[i]
        raw = RUST_RAW.match(text, i) if rust and not (i and (text[i - 1].isalnum() or text[i - 1] == "_")) else None
        if text.startswith("//", i):
            j = text.find("\n", i)
            j = n if j < 0 else j
            comments.append((text.count("\n", 0, i) + 1, text[i + 2:j].lstrip("/!")))
            i = j
        elif text.startswith("/*", i):
            j = text.find("*/", i)
            j = n if j < 0 else j + 2
            first = text.count("\n", 0, i) + 1
            comments.extend((first + k, part.strip(" *")) for k, part in enumerate(text[i + 2:j - 2].split("\n")))
            code.append("\n" * text.count("\n", i, j))
            i = j
        elif raw:
            end = text.find('"' + raw.group(1), raw.end())
            end = n if end < 0 else end + 1 + len(raw.group(1))
            code.append('""' + "\n" * text.count("\n", i, end))
            i = end
        elif not rust and c == "/" and REGEX_PRECEDER.search(text[max(0, i - 12):i]) and TS_REGEX.match(text, i):
            code.append("/r/")
            i = TS_REGEX.match(text, i).end()
        elif rust and c == "'":
            char = RUST_CHAR.match(text, i)
            code.append("''" if char else c)
            i = char.end() if char else i + 1
        elif c in "\"'`":
            j = i + 1
            while j < n and text[j] != c:
                j += 2 if text[j] == "\\" else 1
            code.append(c + c + "\n" * text.count("\n", i, j))
            i = j + 1
        else:
            code.append(c)
            i += 1
    return "".join(code), comments


def balanced_end(text, start):
    """Indice do parenteses que fecha o que abre em `start`."""
    depth = 0
    for k in range(start, len(text)):
        depth += text[k] == "("
        depth -= text[k] == ")"
        if depth == 0:
            return k
    return len(text)


def function_name(header, rust):
    """Nome da funcao se o cabecalho que antecede o `{` e de uma funcao, senao None."""
    if rust:
        found = RUST_FN.search(header)
        return found.group(1) if found else None
    stripped = header.strip()
    found = TS_FUNCTION.search(stripped)
    if found:
        return found.group(1) or "anonima"
    if stripped.endswith("=>"):
        named = re.search(r"(\w+)\s*[:=]\s*(?:async\s*)?[(\w]", stripped)
        return named.group(1) if named else "seta"
    method = TS_METHOD.match(stripped)
    if method and method.group(1) not in TS_NOT_METHOD and re.search(r"\)\s*(:[^{;]+)?$", stripped):
        return method.group(1)
    return None


def count_params(header):
    clean = header.replace("->", "  ").replace("=>", "  ")
    start = clean.find("(")
    if start < 0:
        return 1 if re.search(r"\w\s*$", clean) else 0
    params = clean[start + 1:balanced_end(clean, start)]
    depth, count = 0, (1 if params.strip() else 0)
    for ch in params:
        depth += ch in "(<[{"
        depth -= ch in ")>]}"
        count += ch == "," and depth == 0
    return count - (1 if params.strip().endswith(",") else 0)


def check_functions(path, code_lines, rust):
    """Acha funcoes por chaves: tamanho, aninhamento, parametros e returns. Devolve (primeira, ultima) de cada uma."""
    stack, functions, header = [], [], ""
    fn_start = fn_name = None
    nesting = max_nesting = inline_braces = open_pairs = 0
    for no, line in enumerate(code_lines, 1):
        for ch in line:
            outside = "f" not in stack
            open_pairs += outside and ((ch in "([") - (ch in ")]"))
            if outside and ch == "{" and open_pairs > 0 and not re.search(r"(=>|\))\s*$", header):
                inline_braces += 1
                header += ch
            elif outside and ch == "}" and inline_braces:
                inline_braces -= 1
                header += ch
            elif ch == "{":
                name = None if "f" in stack else function_name(header, rust)
                if "f" in stack:
                    counted = bool(NESTING_HEADER.search(header)) and not re.match(r"\s*match\b", header)
                    stack.append("b" if counted else "n")
                    nesting += counted
                    max_nesting = max(max_nesting, nesting)
                elif name is not None:
                    stack.append("f")
                    fn_start, fn_name, nesting, max_nesting = no, name, 0, 0
                    count = count_params(header)
                    open_pairs = 0
                    if count > MAX_PARAMS:
                        report(path, no, "legibilidade",
                               f"{name} tem {count} parametros (maximo {MAX_PARAMS}): agrupe em uma struct")
                else:
                    stack.append("o")
                header = ""
            elif ch == "}":
                kind = stack.pop() if stack else "o"
                nesting -= kind == "b"
                if kind == "f":
                    close_function(path, code_lines, fn_name, fn_start, no, max_nesting)
                    functions.append((fn_start, no))
                header = ""
            elif ch == ";" and not (outside and open_pairs > 0):
                header = ""
            else:
                header += ch
        header += "\n"
    return functions


def close_function(path, code_lines, name, first, last, max_nesting):
    length = last - first + 1
    if length > MAX_FUNCTION_LINES:
        report(path, first, "legibilidade", f"{name} tem {length} linhas (maximo {MAX_FUNCTION_LINES}): divida")
    if max_nesting > MAX_NESTING:
        report(path, first, "legibilidade",
               f"{name} aninha {max_nesting} niveis (maximo {MAX_NESTING}): use retorno antecipado ou extraia")
    if len(re.findall(r"\breturn\b", "\n".join(code_lines[first - 1:last]))) > MAX_RETURNS:
        flag(path, first, "returns")


def check_conditions(path, code_lines):
    text = "\n".join(code_lines)
    for found in CONDITION_START.finditer(text):
        end, depth = found.end(), 0
        while end < len(text) and not (text[end] in "{;" and depth == 0) and not text.startswith("=>", end):
            depth += (text[end] == "(") - (text[end] == ")")
            end += 1
        if len(re.findall(r"&&|\|\|", text[found.end():end])) + 1 > MAX_CONDITION_TERMS:
            flag(path, text.count("\n", 0, found.start()) + 1, "condicao")


def check_text_rules(path, raw_lines, comments):
    generated = any(GENERATED.search(line) for line in raw_lines[:5])
    for no, line in enumerate(raw_lines, 1):
        if len(line) > MAX_COLUMNS and not generated:
            report(path, no, "legibilidade", f"linha com {len(line)} colunas (maximo {MAX_COLUMNS})")
    in_fence = False
    for no, text in comments:
        if text.strip().startswith("```"):
            in_fence = not in_fence
            continue
        if in_fence:
            continue
        if PATCH_COMMENT.search(text):
            report(path, no, "legibilidade", "comentario de remendo ou historico: explique so o porque")
        if COMMENT_PUNCTUATION.search(COMMENT_QUOTED.sub("", text)):
            report(path, no, "legibilidade", "comentario com ponto e virgula ou travessao: use ponto ou virgula")


def indent_of(line):
    return len(line) - len(line.lstrip())


def opener_of(code_lines, index):
    """Linha que abre o bloco fechado em `index`: a anterior mais a esquerda ou igual."""
    indent = indent_of(code_lines[index])
    for j in range(index - 1, -1, -1):
        if code_lines[j].strip() and indent_of(code_lines[j]) <= indent:
            return code_lines[j]
    return ""


def check_after_block(path, raw_lines, code_lines, body):
    for i in body:
        if not BLOCK_CLOSE.match(code_lines[i]) or not CONTROL_START.match(opener_of(code_lines, i)):
            continue
        k = i + 1
        while k < len(raw_lines) and raw_lines[k].strip() and not code_lines[k].strip():
            k += 1
        touching = k == i + 1 or raw_lines[i + 1].strip()
        if touching and k < len(raw_lines) and code_lines[k].strip() and not NOT_STATEMENT.match(code_lines[k]):
            flag(path, i + 1, "sem-respiro-apos-bloco")


def check_before_block(path, raw_lines, code_lines, body):
    for i in body:
        if not CONTROL_OPEN.match(code_lines[i]) or not raw_lines[i - 1].strip():
            continue
        previous = code_lines[i - 1]
        opens_paragraph = i < 2 or not raw_lines[i - 2].strip() or code_lines[i - 2].rstrip().endswith("{")
        if JUMP.match(previous) or (LOOSE_CALL.match(previous) and not opens_paragraph):
            flag(path, i + 1, "sem-respiro-antes-de-bloco")


def data_line_indexes(code_lines, body):
    """Linhas de tabelas (literais, listas, bracos de match) que nao contam como bloco de codigo."""
    data, table_indent = set(), None
    for i in body:
        line = code_lines[i]
        if table_indent is not None:
            data.add(i)
            if line.strip()[:1] in "}])" and indent_of(line) <= table_indent:
                table_indent = None
        elif DATA_OPEN.search(line) and not CONTROL_START.match(line):
            data.add(i)
            table_indent = indent_of(line)
        elif ARM_LINE.search(line):
            data.add(i)
    return data


def check_long_runs(path, raw_lines, code_lines, body):
    data = data_line_indexes(code_lines, body)
    run = start = 0
    for i in body:
        if not raw_lines[i].strip():
            run = 0
        elif i not in data:
            start = start if run else i + 1
            run += 1
            if run == MAX_BLOCK_LINES + 1:
                flag(path, start, "bloco-longo")


def check_spacing(path, raw_lines, code_lines, functions):
    for first, last in functions:
        body = range(first, last - 1)
        check_after_block(path, raw_lines, code_lines, body)
        check_before_block(path, raw_lines, code_lines, body)
        check_long_runs(path, raw_lines, code_lines, body)


def lint(path, name):
    raw = path.read_text(encoding="utf-8", errors="replace")
    raw_lines = raw.splitlines()
    if len(raw_lines) > MAX_FILE_LINES:
        report(name, 1, "legibilidade", f"{len(raw_lines)} linhas (maximo {MAX_FILE_LINES}): separe responsabilidades")
    code, comments = scan(raw, path.suffix == ".rs")
    code_lines = code.splitlines()
    waived = {no for no, line in enumerate(raw_lines, 1) if WAIVER.search(line)}
    waived |= {no + 1 for no in waived if raw_lines[no - 1].strip().startswith("//")}
    before, before_hits = len(problems), len(ratchet_hits)
    check_text_rules(name, raw_lines, comments)
    check_conditions(name, code_lines)
    for no, line in enumerate(code_lines, 1):
        if any(m.group(1) not in SHORT_NAME_WHITELIST for m in SHORT_NAME.finditer(line)):
            flag(name, no, "nome-curto")
    functions = check_functions(name, code_lines, path.suffix == ".rs")
    if not any(GENERATED.search(line) for line in raw_lines[:5]):
        check_spacing(name, raw_lines, code_lines, functions)
    problems[before:] = [p for p in problems[before:] if int(p.split(":")[1].split(",")[0]) not in waived]
    ratchet_hits[before_hits:] = [h for h in ratchet_hits[before_hits:] if h[1] not in waived]


def load_baseline(baseline):
    counts = {}
    if baseline.exists():
        for line in baseline.read_text().splitlines():
            name, rule, count = line.rsplit("|", 2)
            counts[(name, rule)] = int(count)
    return counts


def write_baseline(baseline, current):
    lines = [f"{name}|{rule}|{count}" for (name, rule), count in sorted(current.items())]
    baseline.write_text("\n".join(lines) + ("\n" if lines else ""))
    print(f"lint: baseline gravado em {baseline}")


def check_ratchet(baseline, update):
    current = Counter((name, rule) for name, _, rule in ratchet_hits)
    if update and not baseline.exists():
        return write_baseline(baseline, current)
    previous = load_baseline(baseline)
    regressions = sorted(key for key, count in current.items() if count > previous.get(key, 0))
    for name, rule in regressions:
        lines = [str(line) for n, line, r in ratchet_hits if (n, r) == (name, rule)]
        report(name, ",".join(lines[:8]), rule,
               f"{current[(name, rule)]} ocorrencias, baseline {previous.get((name, rule), 0)}: nao pode subir"
               + (f" ({RATCHET_HINTS[rule]})" if rule in RATCHET_HINTS else ""))
    if update and not regressions:
        write_baseline(baseline, current)


def source_files():
    for root in ROOTS:
        for path in sorted(Path(root).rglob("*")):
            name = path.as_posix()
            skipped = SKIP_PARTS & set(path.parts) or name.startswith(SKIP_PREFIXES)
            if path.suffix in SUFFIXES and path.is_file() and not skipped:
                yield path, name


NEUTRAL_STRINGS = {"AppName", "PrepareStart", "PrepareSeconds", "MapNorth", "LanguageEnglish", "LanguagePortuguese"}


def check_string_pairs():
    path = Path("watch/resources/strings/strings.xml")
    for number, line in enumerate(path.read_text().splitlines(), 1):
        found = re.search(r'<string id="(\w+)">([^<]*)</string>', line)
        if found and "|" not in found.group(2) and found.group(1) not in NEUTRAL_STRINGS:
            report(path, number, "legibilidade", f"texto {found.group(1)} sem par inglês|português")


def main():
    option = next((a.split("=", 1)[1] for a in sys.argv if a.startswith("--baseline=")), "")
    baseline = Path(option) if option else Path(__file__).with_name(BASELINE_NAME)
    scanned = 0
    for path, name in source_files():
        lint(path, name)
        scanned += 1
    check_string_pairs()
    if not scanned:
        report("lint.py", 1, "legibilidade", "nenhum arquivo varrido: confira ROOTS")
    check_ratchet(baseline, "--update" in sys.argv)
    if problems:
        print(f"lint: {len(problems)} problema(s)")
        print("\n".join("  " + p for p in problems))
        sys.exit(1)
    print("lint ok")


if __name__ == "__main__":
    main()
