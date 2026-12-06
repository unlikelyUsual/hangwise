export function parseJsonBody(raw: string | Buffer | undefined | null): unknown {
  const text = raw == null ? "" : typeof raw === "string" ? raw : raw.toString("utf8");
  if (text.trim() === "") {
    return {};
  }
  return JSON.parse(text);
}
