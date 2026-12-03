import { describe, expect, it } from "vitest";
import { add } from "./main";

describe("add", () => {
  it("additionne", () => {
    expect(add(1, 2)).toBe(3);
  });
});
