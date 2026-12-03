import { problem } from "./responses";

// Lê o corpo em pedaços e para ao passar do limite, sem confiar no Content-Length declarado.
export async function readBoundedText(request: Request, maxBytes: number): Promise<string | null> {
    const reader = request.body?.getReader();
    const chunks: Uint8Array[] = [];
    let received = 0;

    while (reader !== undefined) {
        const { done, value } = await reader.read();

        if (done) {
            break;
        }

        received += value.byteLength;

        if (received > maxBytes) {
            await reader.cancel();

            return null;
        }

        chunks.push(value);
    }

    return new TextDecoder("utf-8", { fatal: true, ignoreBOM: false }).decode(joinChunks(chunks, received));
}

function joinChunks(chunks: Uint8Array[], totalBytes: number): Uint8Array {
    const joined = new Uint8Array(totalBytes);
    let offset = 0;

    for (const chunk of chunks) {
        joined.set(chunk, offset);
        offset += chunk.byteLength;
    }

    return joined;
}

export type JsonBody = { ok: true; value: unknown } | { ok: false; response: Response };

// Exige application/json, lê até o limite e entrega o JSON ou a resposta de erro pronta. Com requireLength, recusa
// também o corpo sem Content-Length. O limite vale pelos bytes realmente lidos, com ou sem o cabeçalho.
export async function readJsonBody(request: Request, maxBytes: number, requireLength = true): Promise<JsonBody> {
    const length = Number(request.headers.get("Content-Length"));
    const hasLength = Number.isInteger(length) && length > 0;
    const fail = (message: string, status: number): JsonBody => ({ ok: false, response: problem(message, status) });

    if (!(request.headers.get("Content-Type") ?? "").startsWith("application/json")) {
        return fail("send application/json", 415);
    }

    if (requireLength && !hasLength) {
        return fail("Content-Length required", 411);
    }

    const text =
        hasLength && length > maxBytes ? null : await readBoundedText(request, maxBytes).catch(() => undefined);

    if (text === undefined) {
        return fail("unreadable body or not utf-8", 400);
    }

    if (text === null) {
        return fail("body too large", 413);
    }

    try {
        return { ok: true, value: JSON.parse(text) as unknown };
    } catch (error) {
        return fail(error instanceof Error ? error.message : "invalid json", 400);
    }
}
