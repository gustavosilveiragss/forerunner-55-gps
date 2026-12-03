import { SLOT_COUNT, type RouteSummary } from "../../site/src/slots";
import type { RouteInput } from "./routeInput";

export type { RouteSummary };
type RouteMetadata = Omit<RouteSummary, "slot">;

const keyPrefix = "route:";
// Teto da resposta do GET: entre o maior valor baixado em base64 (10932 B) e em números (14541 B).
// A resposta com nomes de rua não foi medida no relógio (docs/limites-do-relogio.md).
const maxStoredBytes = 12000;
// Os nomes viram um único valor no Storage do relógio e uma lista na RAM durante a pedalada. Esse teto os mantém
// abaixo dos 4 KB que o Storage gravou nos testes.
const maxStreetsBytes = 2500;
const separatorBytes = 1;
const blankNameBytes = 2 + separatorBytes;

const keyOf = (slot: number): string => `${keyPrefix}${slot}`;
const byteLength = (text: string): number => new TextEncoder().encode(text).length;

function isOptionalNumber(value: unknown): boolean {
    return value === undefined || typeof value === "number";
}

function isMetadata(value: unknown): value is RouteMetadata {
    const fields = value as Partial<RouteMetadata> | null;

    const hasText = typeof fields?.name === "string" && typeof fields.updatedAt === "string";
    const hasCounts = [fields?.meters, fields?.maneuvers, fields?.named].every(isOptionalNumber);

    return hasText && hasCounts && typeof fields?.bytes === "number";
}

export async function listRoutes(kv: KVNamespace): Promise<Array<RouteSummary | null>> {
    const listing = await kv.list({ prefix: keyPrefix });
    const summaries = new Map<number, RouteSummary>();

    for (const key of listing.keys) {
        const slot = Number(key.name.slice(keyPrefix.length));

        if (isMetadata(key.metadata)) {
            summaries.set(slot, { slot, ...key.metadata });
        }
    }

    return Array.from({ length: SLOT_COUNT }, (_, index) => summaries.get(index + 1) ?? null);
}

export function readRoute(kv: KVNamespace, slot: number): Promise<string | null> {
    return kv.get(keyOf(slot));
}

// Mantém os nomes das primeiras curvas que cabem no orçamento e esvazia as demais, sem mudar a quantidade.
export function fitStreets(streets: string[], budgetBytes: number): string[] {
    const kept: string[] = [];
    let used = streets.length * blankNameBytes;

    for (const street of streets) {
        used += byteLength(JSON.stringify(street)) + separatorBytes - blankNameBytes;

        if (used > budgetBytes) {
            break;
        }

        kept.push(street);
    }

    return [...kept, ...Array<string>(streets.length - kept.length).fill("")];
}

export async function saveRoute(kv: KVNamespace, slot: number, input: RouteInput): Promise<RouteSummary> {
    const updatedAt = new Date().toISOString();
    const base = { name: input.name, d: input.encoded, updatedAt, meters: input.lengthMeters };
    const room = maxStoredBytes - byteLength(JSON.stringify({ ...base, streets: [] }));
    const budget = Math.min(room, maxStreetsBytes);
    const streets = fitStreets(input.streets, budget);
    const named = streets.filter((street) => street.length > 0).length;
    const metadata = {
        name: input.name,
        bytes: input.byteLength,
        updatedAt,
        meters: input.lengthMeters,
        maneuvers: input.maneuverCount,
        named,
    };
    await kv.put(keyOf(slot), JSON.stringify(named > 0 ? { ...base, streets } : base), { metadata });

    return { slot, ...metadata };
}

export function removeRoute(kv: KVNamespace, slot: number): Promise<void> {
    return kv.delete(keyOf(slot));
}
