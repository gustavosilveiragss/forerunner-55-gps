export type Language = "en" | "pt-BR";

// O Worker também carrega este módulo, sem navegador: só o que existir no ambiente é usado.
type Environment = {
    localStorage?: { getItem(key: string): string | null; setItem(key: string, value: string): void };
    document?: { documentElement: { setAttribute(name: string, value: string): void } };
};

const environment = globalThis as unknown as Environment;
const storageKey = "language";
const fallbackLanguage: Language = "en";

const english = {
    pairingCode: "Watch code",
    pairingHint: "On the watch: Bike GPS, Site code.",
    pairingSubmit: "Sign in",
    pairingEnter: "Sign in with the code from your watch.",
    pairingInvalid: "Invalid code: it has 6 letters or digits.",
    pairingRejected: "Invalid or expired code. Ask for a new one on the watch.",
    tooManyAttempts: "Too many attempts. Wait a minute and try again.",
    serverUnavailable: "The server is unavailable. Try again.",
    unexpectedError: "unexpected error",
    slotName: "Route {number}",
    slotEmpty: "Empty",
    uploadGpx: "Upload GPX",
    replaceGpx: "Replace GPX",
    remove: "Remove",
    maneuverEntry: "in {distance}: {label}",
    previewSummary: "{distance} · {turns} turns · {bytes} B",
    nameLabel: "Name on the watch",
    sendTo: "Send to {slot}",
    send: "Send",
    cancel: "Cancel",
    retryStreets: "Look up street names again",
    lookingUpStreets: "Looking up street names...",
    noStreetNames: "No street names: the map server did not answer.",
    sent: "Sent.",
    sentStreets: " Street name on {named} of {turns} turns.",
    sentWatchNote: " The watch may take a few minutes to see the route.",
    removed: "Route removed.",
    ageNow: "now",
    ageMinutes: "{count} min ago",
    ageHours: "{count} h ago",
    ageDays: "{count} d ago",
    kindSlightLeft: "Slight left",
    kindLeft: "Left",
    kindSharpLeft: "Sharp left",
    kindSlightRight: "Slight right",
    kindRight: "Right",
    kindSharpRight: "Sharp right",
    kindUTurn: "U-turn",
    errorUnexpectedResponse: "unexpected response from the server",
    errorUnexpectedMapResponse: "unexpected response from the map server",
    errorGpxCoordinate: "GPX with an invalid coordinate",
    errorGpxNoTrack: "GPX without a track of at least 2 points",
    errorAntimeridian: "route crosses the antimeridian, which is not supported",
    errorTooManyPoints: "route would need {points} points, above the limit of {limit}",
    errorTooShort: "track with less than {meters} m of movement",
    errorTooManyTurns: "route with {turns} turns, above the limit of {limit}",
    errorTooManyBytes: "compiled route with {bytes} bytes, above the limit of {limit}",
    errorFormatSize: "route with {points} points and {turns} maneuvers outside the format",
    errorFormatCoordinate: "route with a coordinate out of range",
    errorFormatManeuvers: "maneuvers outside the inner part of the route or out of order",
    errorFormatLongLeg: "leg too long for the format",
};

export type MessageKey = keyof typeof english;

const portuguese: Record<MessageKey, string> = {
    pairingCode: "Código do relógio",
    pairingHint: "No relógio: Bike GPS, Código do site.",
    pairingSubmit: "Entrar",
    pairingEnter: "Entre com o código do relógio.",
    pairingInvalid: "Código inválido: são 6 letras ou números.",
    pairingRejected: "Código inválido ou vencido. Peça outro no relógio.",
    tooManyAttempts: "Tentativas demais. Espere um minuto e tente de novo.",
    serverUnavailable: "O servidor está indisponível. Tente de novo.",
    unexpectedError: "erro inesperado",
    slotName: "Rota {number}",
    slotEmpty: "Vazia",
    uploadGpx: "Enviar GPX",
    replaceGpx: "Trocar GPX",
    remove: "Remover",
    maneuverEntry: "em {distance}: {label}",
    previewSummary: "{distance} · {turns} curvas · {bytes} B",
    nameLabel: "Nome no relógio",
    sendTo: "Enviar para {slot}",
    send: "Enviar",
    cancel: "Cancelar",
    retryStreets: "Buscar nomes de rua de novo",
    lookingUpStreets: "Buscando os nomes das ruas...",
    noStreetNames: "Sem nomes de rua: o servidor de mapas não respondeu.",
    sent: "Enviada.",
    sentStreets: " Nome de rua em {named} de {turns} curvas.",
    sentWatchNote: " O relógio pode levar alguns minutos para enxergar a rota.",
    removed: "Rota removida.",
    ageNow: "agora",
    ageMinutes: "há {count} min",
    ageHours: "há {count} h",
    ageDays: "há {count} d",
    kindSlightLeft: "Leve à esquerda",
    kindLeft: "Esquerda",
    kindSharpLeft: "Forte à esquerda",
    kindSlightRight: "Leve à direita",
    kindRight: "Direita",
    kindSharpRight: "Forte à direita",
    kindUTurn: "Retorno",
    errorUnexpectedResponse: "resposta inesperada do servidor",
    errorUnexpectedMapResponse: "resposta inesperada do servidor de mapas",
    errorGpxCoordinate: "GPX com coordenada inválida",
    errorGpxNoTrack: "GPX sem trilha com pelo menos 2 pontos",
    errorAntimeridian: "rota cruza o antimeridiano, o que não é suportado",
    errorTooManyPoints: "rota exigiria {points} pontos, acima do limite de {limit}",
    errorTooShort: "trilha com menos de {meters} m de deslocamento",
    errorTooManyTurns: "rota com {turns} curvas, acima do limite de {limit}",
    errorTooManyBytes: "rota compilada com {bytes} bytes, acima do limite de {limit}",
    errorFormatSize: "rota com {points} pontos e {turns} manobras fora do formato",
    errorFormatCoordinate: "rota com coordenada fora da faixa",
    errorFormatManeuvers: "manobras fora do trecho interno da rota ou fora de ordem",
    errorFormatLongLeg: "trecho longo demais para o formato",
};

const catalogs: Record<Language, Record<MessageKey, string>> = { en: english, "pt-BR": portuguese };
let current: Language = fallbackLanguage;

function isLanguage(value: unknown): value is Language {
    return value === "en" || value === "pt-BR";
}

function readStoredLanguage(): unknown {
    try {
        return environment.localStorage?.getItem(storageKey);
    } catch {
        return null;
    }
}

// O padrão é o inglês. Só o que a pessoa escolheu no seletor, e ficou guardado, muda isso.
export function initLanguage(): void {
    const stored = readStoredLanguage();
    current = isLanguage(stored) ? stored : fallbackLanguage;
    environment.document?.documentElement.setAttribute("lang", current);
}

export function currentLanguage(): Language {
    return current;
}

export function setLanguage(language: Language): void {
    current = language;

    try {
        environment.localStorage?.setItem(storageKey, language);
    } catch {
        // Sem armazenamento a escolha vale só até recarregar a página.
    }

    environment.document?.documentElement.setAttribute("lang", language);
}

export function t(key: MessageKey, values: Record<string, string | number> = {}): string {
    return catalogs[current][key].replace(/\{(\w+)\}/g, (match, name: string) => String(values[name] ?? match));
}

export function formatNumber(value: number, fractionDigits: number): string {
    return new Intl.NumberFormat(current, {
        minimumFractionDigits: fractionDigits,
        maximumFractionDigits: fractionDigits,
    }).format(value);
}
