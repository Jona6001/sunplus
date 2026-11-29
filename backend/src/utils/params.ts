import { HttpError } from "./httpError";

/** TMDB solo permite paginar hasta la página 500. */
export const TMDB_MAX_PAGE = 500;

function firstString(value: unknown): string | undefined {
  if (typeof value === "string") return value;
  if (Array.isArray(value) && typeof value[0] === "string") return value[0];
  return undefined;
}

export function parsePage(value: unknown): number {
  const raw = firstString(value);
  if (raw === undefined || raw === "") return 1;
  const page = Number.parseInt(raw, 10);
  if (!Number.isInteger(page) || page < 1 || page > TMDB_MAX_PAGE) {
    throw new HttpError(400, `"page" debe ser un entero entre 1 y ${TMDB_MAX_PAGE}`);
  }
  return page;
}

export function parsePositiveInt(value: unknown, name: string): number {
  const raw = firstString(value) ?? "";
  const n = Number(raw);
  if (!/^\d+$/.test(raw) || !Number.isSafeInteger(n) || n < 1) {
    throw new HttpError(400, `"${name}" debe ser un entero positivo`);
  }
  return n;
}

export function parseRequiredString(value: unknown, name: string, maxLength = 200): string {
  const raw = firstString(value)?.trim() ?? "";
  if (raw.length === 0) throw new HttpError(400, `Falta el parámetro "${name}"`);
  if (raw.length > maxLength) throw new HttpError(400, `"${name}" es demasiado largo`);
  return raw;
}
