import { readJsonBody } from "./body";
import { json, methodNotAllowed, problem } from "./responses";

const maxLogBodyBytes = 16384;
const maxLogTextBytes = 8192;
const maxLines = 200;
const maxListPages = 10;
const maxKeysPerGet = 100;
const maxSequence = 999999;
const sequenceDigits = 6;
const retentionSeconds = 14 * 24 * 60 * 60;
const keyPrefix = "log:";
const ridePattern = /^[0-9a-z]{4,16}$/;
const ridePath = /^\/api\/logs\/([0-9a-z]{4,16})$/;

type LogMetadata = { ride: string; sequence: number; bytes: number; at: string };
type LogInput = { ride: string; sequence: number; text: string };

class InvalidLog extends Error {}

function isSequence(value: unknown): value is number {
    return Number.isInteger(value) && (value as number) >= 0 && (value as number) <= maxSequence;
}

function isLineList(value: unknown): value is string[] {
    return (
        Array.isArray(value) &&
        value.length >= 1 &&
        value.length <= maxLines &&
        value.every((line) => typeof line === "string")
    );
}

function parseLog(value: unknown): LogInput {
    const fields = (typeof value === "object" && value !== null ? value : {}) as Record<string, unknown>;
    const { ride, seq, lines } = fields;

    if (typeof ride !== "string" || !ridePattern.test(ride)) {
        throw new InvalidLog("ride must have 4 to 16 lowercase letters or digits");
    }

    if (!isSequence(seq)) {
        throw new InvalidLog(`seq must be an integer from 0 to ${maxSequence}`);
    }

    if (!isLineList(lines)) {
        throw new InvalidLog(`lines must be a list of 1 to ${maxLines} texts`);
    }

    const text = lines.map((line) => `${line}\n`).join("");

    if (new TextEncoder().encode(text).length > maxLogTextBytes) {
        throw new InvalidLog(`lines must add up to at most ${maxLogTextBytes} bytes`);
    }

    return { ride, sequence: seq, text };
}

const keyOf = (ride: string, sequence: number): string =>
    `${keyPrefix}${ride}:${String(sequence).padStart(sequenceDigits, "0")}`;

async function saveLog(request: Request, kv: KVNamespace): Promise<Response> {
    const body = await readJsonBody(request, maxLogBodyBytes, false);

    if (!body.ok) {
        return body.response;
    }

    try {
        const { ride, sequence, text } = parseLog(body.value);
        const metadata: LogMetadata = {
            ride,
            sequence,
            bytes: new TextEncoder().encode(text).length,
            at: new Date().toISOString(),
        };
        await kv.put(keyOf(ride, sequence), text, { metadata, expirationTtl: retentionSeconds });

        return json({ ok: true });
    } catch (error) {
        if (error instanceof InvalidLog) {
            return problem(error.message, 400);
        }

        throw error;
    }
}

// O list do KV devolve até 1000 chaves por vez. Segue o cursor até acabar ou até maxListPages.
async function listKeys(kv: KVNamespace, prefix: string): Promise<KVNamespaceListKey<unknown>[]> {
    const keys: KVNamespaceListKey<unknown>[] = [];
    let cursor: string | undefined;

    for (let page = 0; page < maxListPages; page++) {
        const listing = await kv.list({ prefix, cursor });
        keys.push(...listing.keys);

        if (listing.list_complete) {
            break;
        }

        cursor = listing.cursor;
    }

    return keys;
}

async function listRides(kv: KVNamespace): Promise<Response> {
    const rides = new Map<string, { ride: string; parts: number; bytes: number; lastAt: string }>();

    for (const key of await listKeys(kv, keyPrefix)) {
        const metadata = key.metadata as LogMetadata | null;

        if (metadata === null) {
            continue;
        }

        const current = rides.get(metadata.ride) ?? { ride: metadata.ride, parts: 0, bytes: 0, lastAt: "" };
        rides.set(metadata.ride, {
            ride: metadata.ride,
            parts: current.parts + 1,
            bytes: current.bytes + metadata.bytes,
            lastAt: metadata.at > current.lastAt ? metadata.at : current.lastAt,
        });
    }

    return json({ rides: [...rides.values()].sort((first, second) => second.lastAt.localeCompare(first.lastAt)) });
}

// Lê as partes em lotes: um get de várias chaves conta como uma só operação do KV, e cada Worker tem poucas por pedido.
async function readRide(kv: KVNamespace, ride: string): Promise<Response> {
    const names = (await listKeys(kv, `${keyPrefix}${ride}:`)).map((key) => key.name).sort();

    if (names.length === 0) {
        return problem("empty log", 404);
    }

    let text = "";

    for (let start = 0; start < names.length; start += maxKeysPerGet) {
        const batch = await kv.get(names.slice(start, start + maxKeysPerGet), "text");
        text += names
            .slice(start, start + maxKeysPerGet)
            .map((name) => batch.get(name) ?? "")
            .join("");
    }

    const headers = {
        "Content-Type": "text/plain; charset=utf-8",
        "Cache-Control": "no-store",
        "X-Content-Type-Options": "nosniff",
    };

    return new Response(text, { status: 200, headers });
}

export async function handleLogs(request: Request, kv: KVNamespace, pathname: string): Promise<Response> {
    if (pathname === "/api/logs") {
        if (request.method === "POST") {
            return saveLog(request, kv);
        }

        return request.method === "GET" ? listRides(kv) : methodNotAllowed("GET, POST");
    }

    const ride = ridePath.exec(pathname)?.[1];

    if (ride === undefined) {
        return problem("not found", 404);
    }

    return request.method === "GET" ? readRide(kv, ride) : methodNotAllowed("GET");
}
