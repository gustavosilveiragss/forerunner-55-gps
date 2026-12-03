import { pairingAlphabet } from "../../site/src/pairingCode";

const keyPrefix = "pair:";
export const codeLifetimeSeconds = 300;
const millisecondsPerSecond = 1000;
const alphabetMask = pairingAlphabet.length - 1;

// O alfabeto tem 32 símbolos, então byte & 31 sorteia sem viés.
export function codeFromBytes(bytes: Uint8Array): string {
    return Array.from(bytes, (byte) => pairingAlphabet.charAt(byte & alphabetMask)).join("");
}

// Cada código é uma chave própria, com a hora em que vence. Pode haver mais de um ativo ao mesmo tempo.
export async function issuePairingCode(kv: KVNamespace, now: number, randomBytes: Uint8Array): Promise<string> {
    const code = codeFromBytes(randomBytes);
    const expiresAt = now + codeLifetimeSeconds * millisecondsPerSecond;
    await kv.put(`${keyPrefix}${code}`, String(expiresAt), { expirationTtl: codeLifetimeSeconds });

    return code;
}

// Palpite errado só lê. Nada é gravado por quem não tem segredo, então não há contador para corromper
// nem cota de escrita para esgotar. O teto de tentativas fica no limitador de pedidos.
export async function redeemPairingCode(kv: KVNamespace, submitted: string, now: number): Promise<boolean> {
    const key = `${keyPrefix}${submitted}`;
    const expiresAt = Number(await kv.get(key));

    if (!(expiresAt > now)) {
        return false;
    }

    await kv.delete(key);

    return true;
}
