import { beforeEach, describe, expect, it } from "vitest";
import { pairingAlphabet } from "../../site/src/pairingCode";
import { createFakeKv } from "./fakeKv";
import { codeFromBytes, codeLifetimeSeconds, issuePairingCode, redeemPairingCode } from "./pairing";

const now = Date.parse("2026-12-02T12:00:00Z");
const bytes = Uint8Array.from([0, 1, 31, 32, 255, 100]);
let store: KVNamespace;

beforeEach(() => {
    store = createFakeKv();
});

describe("codeFromBytes", () => {
    it("usa so o alfabeto e os 5 bits baixos de cada byte", () => {
        const code = codeFromBytes(bytes);
        expect(code).toHaveLength(6);
        expect(Array.from(code).every((symbol) => pairingAlphabet.includes(symbol))).toBe(true);
        expect(code).toBe([0, 1, 31, 0, 31, 4].map((index) => pairingAlphabet.charAt(index)).join(""));
    });

    it("cobre o alfabeto inteiro sem preferir simbolo nenhum", () => {
        const counts = new Map<string, number>();
        for (let byte = 0; byte < 256; byte++) {
            const symbol = codeFromBytes(Uint8Array.of(byte));
            counts.set(symbol, (counts.get(symbol) ?? 0) + 1);
        }

        expect(counts.size).toBe(32);
        expect(new Set(counts.values())).toEqual(new Set([8]));
    });
});

describe("pareamento", () => {
    it("o codigo emitido vale uma vez so", async () => {
        const code = await issuePairingCode(store, now, bytes);

        expect(await redeemPairingCode(store, code, now + 1000)).toBe(true);
        expect(await redeemPairingCode(store, code, now + 2000)).toBe(false);
    });

    it("recusa codigo que nunca foi emitido", async () => {
        await issuePairingCode(store, now, bytes);

        expect(await redeemPairingCode(store, "AAAAAA", now)).toBe(false);
    });

    it("vale ate o ultimo instante antes do prazo e nunca depois", async () => {
        const code = await issuePairingCode(store, now, bytes);
        const deadline = now + codeLifetimeSeconds * 1000;

        expect(await redeemPairingCode(store, code, deadline)).toBe(false);
        expect(await redeemPairingCode(store, code, deadline - 1)).toBe(true);
    });

    it("pode haver mais de um codigo ativo, cada um com a sua vez", async () => {
        const first = await issuePairingCode(store, now, Uint8Array.from([0, 0, 0, 0, 0, 0]));
        const second = await issuePairingCode(store, now, Uint8Array.from([1, 1, 1, 1, 1, 1]));

        expect(await redeemPairingCode(store, second, now)).toBe(true);
        expect(await redeemPairingCode(store, first, now)).toBe(true);
    });

    it("palpite errado so le: nao grava nem apaga nada", async () => {
        const code = await issuePairingCode(store, now, bytes);
        const writes: string[] = [];
        const watched = {
            get: store.get.bind(store),
            put: async (key: string) => void writes.push(`put ${key}`),
            delete: async (key: string) => void writes.push(`delete ${key}`),
        } as unknown as KVNamespace;

        const guesses = Array.from({ length: 50 }, (_, index) =>
            redeemPairingCode(watched, `W${index}`.padEnd(6, "X"), now),
        );

        expect(await Promise.all(guesses)).not.toContain(true);
        expect(writes).toEqual([]);
        expect(await redeemPairingCode(store, code, now)).toBe(true);
    });

    it("valor corrompido no KV nao resgata nada", async () => {
        await store.put("pair:AAAAAA", "nao e numero");
        await store.put("pair:BBBBBB", "");

        expect(await redeemPairingCode(store, "AAAAAA", now)).toBe(false);
        expect(await redeemPairingCode(store, "BBBBBB", now)).toBe(false);
    });
});
