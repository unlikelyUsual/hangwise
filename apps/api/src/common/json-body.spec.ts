import { parseJsonBody } from "./json-body";

describe("parseJsonBody", () => {
  it("treats an empty or whitespace-only body as an empty object", () => {
    expect(parseJsonBody("")).toEqual({});
    expect(parseJsonBody("   \n")).toEqual({});
    expect(parseJsonBody(Buffer.from(""))).toEqual({});
    expect(parseJsonBody(undefined)).toEqual({});
    expect(parseJsonBody(null)).toEqual({});
  });

  it("parses a valid JSON object or array", () => {
    expect(parseJsonBody('{"holdMinutes":15}')).toEqual({ holdMinutes: 15 });
    expect(parseJsonBody(Buffer.from("[1]"))).toEqual([1]);
  });

  it("rejects malformed JSON", () => {
    expect(() => parseJsonBody("{")).toThrow(SyntaxError);
    expect(() => parseJsonBody("not-json")).toThrow(SyntaxError);
  });
});
