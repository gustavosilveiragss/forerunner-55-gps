import { t } from "./i18n";

export const SLOT_COUNT = 10;
export const maxRouteNameLength = 24;

// meters, maneuvers e named faltam nas rotas gravadas antes de o servidor medir o comprimento e de buscar nomes de rua.
// named é quantas curvas têm nome.
export type RouteSummary = {
    slot: number;
    name: string;
    bytes: number;
    updatedAt: string;
    meters?: number;
    maneuvers?: number;
    named?: number;
};

export function slotLabel(index: number): string {
    if (!Number.isInteger(index) || index < 0 || index >= SLOT_COUNT) {
        throw new RangeError(`slot fora de 0..${SLOT_COUNT - 1}: ${index}`);
    }

    return t("slotName", { number: index + 1 });
}

export function slotLabels(): string[] {
    return Array.from({ length: SLOT_COUNT }, (_, index) => slotLabel(index));
}
