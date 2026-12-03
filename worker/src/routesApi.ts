import { SLOT_COUNT } from "../../site/src/slots";
import { readJsonBody } from "./body";
import { InvalidInput, maxBodyBytes, parseRouteInput } from "./routeInput";
import { json, jsonText, methodNotAllowed, noContent, problem } from "./responses";
import { listRoutes, readRoute, removeRoute, saveRoute } from "./routeStore";

const slotPath = /^\/api\/routes\/([1-9]\d*)$/;

function readSlot(pathname: string): number | null {
    const slot = Number(slotPath.exec(pathname)?.[1]);

    return Number.isInteger(slot) && slot <= SLOT_COUNT ? slot : null;
}

async function putRoute(request: Request, kv: KVNamespace, slot: number): Promise<Response> {
    const body = await readJsonBody(request, maxBodyBytes);

    if (!body.ok) {
        return body.response;
    }

    try {
        return json(await saveRoute(kv, slot, parseRouteInput(body.value)));
    } catch (error) {
        if (error instanceof InvalidInput) {
            return problem(error.message, 400);
        }

        throw error;
    }
}

async function getRoute(kv: KVNamespace, slot: number): Promise<Response> {
    const stored = await readRoute(kv, slot);

    return stored === null ? problem("empty route", 404) : jsonText(stored);
}

async function deleteRoute(kv: KVNamespace, slot: number): Promise<Response> {
    await removeRoute(kv, slot);

    return noContent();
}

export async function handleRoutes(request: Request, kv: KVNamespace, pathname: string): Promise<Response> {
    if (pathname === "/api/routes") {
        return request.method === "GET" ? json({ routes: await listRoutes(kv) }) : methodNotAllowed("GET");
    }

    const slot = readSlot(pathname);

    if (slot === null) {
        return problem("not found", 404);
    }

    if (request.method === "GET") {
        return getRoute(kv, slot);
    }

    if (request.method !== "PUT" && request.method !== "DELETE") {
        return methodNotAllowed("GET, PUT, DELETE");
    }

    return request.method === "PUT" ? putRoute(request, kv, slot) : deleteRoute(kv, slot);
}
