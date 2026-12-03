// Compila um GPX com o mesmo compilador do site e grava watch/emu/generated/EmuRoute.mc, a rota que a compilação de
// emulação semeia nas vagas. Uso: routeSeed.mjs <gpx> <saida.mc>
import { readFileSync, writeFileSync } from "node:fs";
import { bytesToBase64 } from "../../site/src/base64";
import { toMicroDegrees } from "../../site/src/geo";
import { compileRoute } from "../../site/src/routeCompiler";
import { streetSamples } from "../../site/src/streets";

const serverUrl = process.env.BIKE_GPS_URL ?? "https://bike.marmota.dev.br";

function envToken(): string | null {
    try {
        const line = readFileSync(".env.local", "utf8")
            .split("\n")
            .find((entry) => entry.startsWith("BIKE_GPS_TOKEN="));

        return line === undefined ? null : line.slice("BIKE_GPS_TOKEN=".length).trim();
    } catch {
        return null;
    }
}

// Os nomes vêm do mesmo serviço que o site usa. Sem token ou sem rede a rota segue sem nomes.
async function fetchStreets(samples: Array<{ lat: number; lon: number }>): Promise<string[]> {
    const token = envToken();

    if (token === null || samples.length === 0) {
        return [];
    }

    try {
        const response = await fetch(`${serverUrl}/api/streets`, {
            method: "POST",
            headers: { Authorization: `Bearer ${token}`, "Content-Type": "application/json" },
            body: JSON.stringify({ points: samples }),
        });
        const answer = (await response.json()) as { names?: string[] };

        return response.ok && answer.names?.length === samples.length ? answer.names : [];
    } catch {
        return [];
    }
}

const quoted = (text: string): string => `"${text.replaceAll("\\", "\\\\").replaceAll('"', '\\"')}"`;

async function main(): Promise<void> {
    const [gpxPath, outputPath] = process.argv.slice(2);

    if (gpxPath === undefined || outputPath === undefined) {
        throw new Error("uso: routeSeed.mjs <gpx> <saida.mc>");
    }

    const route = compileRoute(readFileSync(gpxPath, "utf8"));
    const origin = route.points[0];
    const samples = streetSamples({ points: route.points, maneuvers: route.maneuvers });
    const streets = await fetchStreets(samples);
    const named = streets.filter((street) => street.length > 0).length;

    const source = [
        "// gerado por scripts/emu.sh. Não editar.",
        "import Toybox.Lang;",
        "",
        "module EmuRoute {",
        `    const ORIGIN_LAT_MICRODEGREES = ${toMicroDegrees(origin?.lat ?? 0)};`,
        `    const ORIGIN_LON_MICRODEGREES = ${toMicroDegrees(origin?.lon ?? 0)};`,
        `    const ENCODED = ${quoted(bytesToBase64(route.bytes))};`,
        `    const STREETS = [${streets.map(quoted).join(", ")}] as Array<String>;`,
        "}",
        "",
    ].join("\n");

    writeFileSync(outputPath, source);
    process.stdout.write(
        `rota: ${route.bytes.length} B, ${Math.round(route.lengthMeters)} m, ${route.maneuvers.length} curvas, ` +
            `${named} com nome de rua\n`,
    );
}

main().catch((error: unknown) => {
    process.stderr.write(`${String(error)}\n`);
    process.exit(1);
});
