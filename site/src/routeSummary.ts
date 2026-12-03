import { formatNumber, t, type MessageKey } from "./i18n";
import type { ManeuverKind } from "./maneuvers";
import type { CompiledRoute } from "./routeCompiler";

const metersPerKilometer = 1000;
const secondsPerMinute = 60;
const minutesPerHour = 60;
const hoursPerDay = 24;
const millisecondsPerSecond = 1000;

const kindLabels: Record<ManeuverKind, MessageKey> = {
    slightLeft: "kindSlightLeft",
    left: "kindLeft",
    sharpLeft: "kindSharpLeft",
    slightRight: "kindSlightRight",
    right: "kindRight",
    sharpRight: "kindSharpRight",
    uTurn: "kindUTurn",
};

export type RoutePreview = {
    distance: string;
    bytes: number;
    maneuvers: Array<{ distance: string; label: string }>;
};

export function formatDistance(meters: number): string {
    if (meters < metersPerKilometer) {
        return `${Math.round(meters)} m`;
    }

    return `${formatNumber(meters / metersPerKilometer, 1)} km`;
}

export function formatAge(updatedAt: string, now: number): string {
    const minutes = Math.floor((now - Date.parse(updatedAt)) / millisecondsPerSecond / secondsPerMinute);

    if (Number.isNaN(minutes) || minutes < 1) {
        return t("ageNow");
    }

    if (minutes < minutesPerHour) {
        return t("ageMinutes", { count: minutes });
    }

    const hours = Math.floor(minutes / minutesPerHour);

    return hours < hoursPerDay
        ? t("ageHours", { count: hours })
        : t("ageDays", { count: Math.floor(hours / hoursPerDay) });
}

// streets traz um nome por curva, vazio onde não há. Sem nomes a lista fica só com o tipo da curva.
export function previewOf(route: CompiledRoute, streets: string[] = []): RoutePreview {
    return {
        distance: formatDistance(route.lengthMeters),
        bytes: route.bytes.length,
        maneuvers: route.maneuvers.map((maneuver, index) => ({
            distance: formatDistance(maneuver.distanceMeters),
            label: [t(kindLabels[maneuver.kind]), streets[index] ?? ""].filter((part) => part.length > 0).join(" · "),
        })),
    };
}
