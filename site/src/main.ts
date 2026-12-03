import { ApiError, createApiClient, redeemPairingCode, type RouteSummary } from "./api";
import { initLanguage, t } from "./i18n";
import { isPairingCode, normalizePairingCode } from "./pairingCode";
import { compileRoute, type CompiledRoute } from "./routeCompiler";
import { suggestRouteName } from "./routeName";
import { previewOf } from "./routeSummary";
import { streetSamples } from "./streets";
import { secureUrlFor } from "./secureUrl";
import { renderLanguageSwitcher, renderPairingForm, renderPreview, renderSlots } from "./view";
import "./style.css";

const tooManyRequests = 429;
const serverErrorFrom = 500;

initLanguage();

const app = document.querySelector<HTMLElement>("#app");
const statusLine = document.querySelector<HTMLElement>("#status");

type Pending = { slot: number; bytes: Uint8Array; name: string; streets: string[] };

const client = createApiClient();
let summaries: Array<RouteSummary | null> = [];

function setStatus(message: string, isError = false): void {
    if (statusLine !== null) {
        statusLine.textContent = message;
        statusLine.className = isError ? "error" : "";
    }
}

function show(content: HTMLElement): void {
    app?.replaceChildren(content);
}

function showPairingForm(message: string): void {
    setStatus(message, message !== "");
    show(renderPairingForm(pair));
}

async function pair(typed: string): Promise<void> {
    const code = normalizePairingCode(typed);

    if (!isPairingCode(code)) {
        setStatus(t("pairingInvalid"), true);

        return;
    }

    try {
        await redeemPairingCode(code);
        await start();
    } catch (error) {
        const rejected = error instanceof ApiError && error.status === 401;
        setStatus(rejected ? t("pairingRejected") : messageOf(error), true);
    }
}

function messageOf(error: unknown): string {
    if (error instanceof ApiError && error.status === tooManyRequests) {
        return t("tooManyAttempts");
    }

    if (error instanceof ApiError && error.status >= serverErrorFrom) {
        return t("serverUnavailable");
    }

    return error instanceof Error ? error.message : t("unexpectedError");
}

function showHome(): void {
    show(
        renderSlots(summaries, Date.now(), {
            onFile: (slot, file) => void guarded(() => prepare(slot, file)),
            onRemove: (slot) => guarded(() => remove(slot)),
        }),
    );
}

async function guarded(action: () => Promise<void>): Promise<void> {
    try {
        await action();
    } catch (error) {
        if (error instanceof ApiError && error.status === 401) {
            showPairingForm(t("pairingEnter"));

            return;
        }

        setStatus(messageOf(error), true);
    }
}

async function refresh(): Promise<void> {
    summaries = await client.list();
    setStatus("");
    showHome();
}

// Uma consulta ao mapa para a rota inteira. Se o servidor de mapas falhar, a rota segue sem nomes (null).
async function findStreets(route: CompiledRoute): Promise<string[] | null> {
    const content = { points: route.points, maneuvers: route.maneuvers };
    const samples = streetSamples(content);

    if (samples.length === 0) {
        return [];
    }

    try {
        return await client.streetNames(samples);
    } catch (error) {
        if (error instanceof ApiError && error.status === 401) {
            throw error;
        }

        return null;
    }
}

async function prepare(slot: number, file: File): Promise<void> {
    const text = await file.text();

    await previewWithStreets(slot, suggestRouteName(text, file.name), compileRoute(text));
}

async function previewWithStreets(slot: number, name: string, route: CompiledRoute): Promise<void> {
    setStatus(t("lookingUpStreets"));
    const found = await findStreets(route);
    const streets = found ?? [];
    const pending: Pending = { slot, bytes: route.bytes, name, streets };

    setStatus(found === null ? t("noStreetNames") : "");
    show(
        renderPreview(slot, name, previewOf(route, streets), {
            onSend: (typedName) => guarded(() => send(pending, typedName)),
            onCancel: showHome,
            onRetryStreets:
                found === null ? (typedName) => guarded(() => previewWithStreets(slot, typedName, route)) : undefined,
        }),
    );
}

async function send(pending: Pending, name: string): Promise<void> {
    const saved = await client.put(pending.slot, name, pending.bytes, pending.streets);
    summaries[pending.slot - 1] = saved;
    setStatus(`${t("sent")}${namedText(saved)}${t("sentWatchNote")}`);
    showHome();
}

function namedText(saved: RouteSummary): string {
    const hasCounts = saved.maneuvers !== undefined && saved.named !== undefined && saved.maneuvers > 0;

    return hasCounts ? t("sentStreets", { named: saved.named ?? 0, turns: saved.maneuvers ?? 0 }) : "";
}

async function remove(slot: number): Promise<void> {
    await client.remove(slot);
    summaries[slot - 1] = null;
    setStatus(t("removed"));
    showHome();
}

async function start(): Promise<void> {
    await guarded(refresh);
}

const secureUrl = secureUrlFor(location.href);

if (secureUrl === null) {
    document.querySelector("header")?.append(renderLanguageSwitcher());
    void start();
} else {
    location.replace(secureUrl);
}
