type Entry = { value: string; metadata: unknown };

// Cobre só o que o Worker usa: get de uma chave ou de várias, put com metadata, delete e list por prefixo com cursor.
// pageSize pequeno permite testar a paginação do list, que no KV real devolve até 1000 chaves por vez.
export function createFakeKv(pageSize = 1000): KVNamespace {
    const entries = new Map<string, Entry>();
    const valueOf = (name: string) => entries.get(name)?.value ?? null;
    const fake = {
        get: async (key: string | string[]) =>
            typeof key === "string" ? valueOf(key) : new Map(key.map((name) => [name, valueOf(name)])),
        put: async (key: string, value: string, options?: { metadata?: unknown; expirationTtl?: number }) => {
            entries.set(key, { value, metadata: options?.metadata ?? null });
        },
        delete: async (key: string) => {
            entries.delete(key);
        },
        list: async (options?: { prefix?: string; cursor?: string }) => {
            const names = [...entries.keys()].filter((name) => name.startsWith(options?.prefix ?? "")).sort();
            const start = Number(options?.cursor ?? 0);
            const keys = names
                .slice(start, start + pageSize)
                .map((name) => ({ name, metadata: entries.get(name)?.metadata }));
            const isComplete = start + pageSize >= names.length;

            return { keys, list_complete: isComplete, cursor: isComplete ? undefined : String(start + pageSize) };
        },
    };

    return fake as unknown as KVNamespace;
}
