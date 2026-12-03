export const pairingCodeLength = 6;
// 32 símbolos sem 0, O, 1 e I, que se confundem na tela do relógio.
// O tamanho é potência de dois para o sorteio não ter viés.
export const pairingAlphabet = "23456789ABCDEFGHJKLMNPQRSTUVWXYZ";

const separators = /[\s-]/g;

export function normalizePairingCode(text: string): string {
    return text.toUpperCase().replace(separators, "");
}

export function isPairingCode(text: string): boolean {
    return (
        text.length === pairingCodeLength && Array.from(text).every((character) => pairingAlphabet.includes(character))
    );
}
