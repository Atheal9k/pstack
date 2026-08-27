// Minimal `expect` over node:assert, covering exactly the matchers these tests
// use. The Cursor original ran on bun, whose test runner ships an expect API;
// node:test does not. A shim keeps the test files unchanged apart from their
// import line, so the port cannot quietly weaken an assertion.

import { AssertionError } from "node:assert";
import { deepStrictEqual } from "node:assert/strict";
import { inspect } from "node:util";

function show(value: unknown): string {
  return inspect(value, { depth: 3, breakLength: 100 });
}

function fail(message: string): never {
  throw new AssertionError({ message });
}

function deepEqual(actual: unknown, expected: unknown): boolean {
  try {
    deepStrictEqual(actual, expected);
    return true;
  } catch {
    return false;
  }
}

/** Recursive partial match: every key in `expected` must match in `actual`. */
function matchesObject(actual: unknown, expected: unknown): boolean {
  if (Array.isArray(expected)) {
    if (!Array.isArray(actual) || actual.length !== expected.length) return false;
    return expected.every((item, index) => matchesObject(actual[index], item));
  }
  if (expected !== null && typeof expected === "object") {
    if (actual === null || typeof actual !== "object") return false;
    return Object.entries(expected).every(([key, value]) =>
      matchesObject((actual as Record<string, unknown>)[key], value),
    );
  }
  return Object.is(actual, expected) || deepEqual(actual, expected);
}

function errorMessage(error: unknown): string {
  if (error instanceof Error) return error.message;
  return String(error);
}

type ThrowExpectation = string | RegExp | Function | undefined;

/** bun's toThrow accepts a substring, a pattern, or an Error constructor. */
function throwMatches(error: unknown, expected: ThrowExpectation): boolean {
  if (expected === undefined) return true;
  if (expected instanceof RegExp) return expected.test(errorMessage(error));
  if (typeof expected === "function") return error instanceof expected;
  return errorMessage(error).includes(expected);
}

function describeThrow(expected: ThrowExpectation): string {
  if (typeof expected === "function" && !(expected instanceof RegExp)) {
    return `an instance of ${expected.name}`;
  }
  return `a message matching ${show(expected)}`;
}

interface Matchers {
  toBe(expected: unknown): void;
  toEqual(expected: unknown): void;
  toContain(expected: unknown): void;
  toMatchObject(expected: unknown): void;
  toHaveLength(expected: number): void;
  toBeInstanceOf(expected: Function): void;
  toBeNull(): void;
  toEndWith(expected: string): void;
  toThrow(expected?: ThrowExpectation): void;
}

function matchers(actual: unknown, negated: boolean): Matchers {
  const verdict = (pass: boolean, describeFailure: string) => {
    if (negated === pass) {
      fail(negated ? `expected NOT ${describeFailure}` : `expected ${describeFailure}`);
    }
  };

  return {
    toBe(expected) {
      verdict(Object.is(actual, expected), `${show(actual)} to be ${show(expected)}`);
    },
    toEqual(expected) {
      verdict(deepEqual(actual, expected), `${show(actual)} to equal ${show(expected)}`);
    },
    toContain(expected) {
      const pass =
        typeof actual === "string"
          ? actual.includes(String(expected))
          : Array.isArray(actual)
            ? actual.some((item) => Object.is(item, expected) || deepEqual(item, expected))
            : fail(`toContain needs a string or array, got ${show(actual)}`);
      verdict(pass, `${show(actual)} to contain ${show(expected)}`);
    },
    toMatchObject(expected) {
      verdict(matchesObject(actual, expected), `${show(actual)} to match ${show(expected)}`);
    },
    toHaveLength(expected) {
      const length = (actual as { length?: number } | null)?.length;
      verdict(length === expected, `${show(actual)} to have length ${expected}, got ${length}`);
    },
    toBeInstanceOf(expected) {
      verdict(
        actual instanceof expected,
        `${show(actual)} to be an instance of ${expected.name}`,
      );
    },
    toBeNull() {
      verdict(actual === null, `${show(actual)} to be null`);
    },
    toEndWith(expected) {
      verdict(
        typeof actual === "string" && actual.endsWith(expected),
        `${show(actual)} to end with ${show(expected)}`,
      );
    },
    toThrow(expected) {
      if (typeof actual !== "function") {
        fail(`toThrow needs a function, got ${show(actual)}`);
      }
      let thrown: unknown;
      let threw = false;
      try {
        (actual as () => unknown)();
      } catch (error) {
        threw = true;
        thrown = error;
      }
      if (!threw) {
        verdict(false, "the function to throw");
        return;
      }
      verdict(
        throwMatches(thrown, expected),
        `a throw of ${describeThrow(expected)}, got ${show(errorMessage(thrown))}`,
      );
    },
  };
}

/** Awaited matchers for `await expect(promise).rejects.<matcher>`. */
function rejects(promise: unknown, negated: boolean) {
  const settle = async (): Promise<unknown> => {
    try {
      await promise;
    } catch (error) {
      return error;
    }
    fail("expected the promise to reject, but it resolved");
  };

  return {
    async toThrow(expected?: ThrowExpectation): Promise<void> {
      const error = await settle();
      if (negated === throwMatches(error, expected)) {
        fail(
          `${negated ? "expected NOT" : "expected"} a rejection of ${describeThrow(expected)}, got ${show(errorMessage(error))}`,
        );
      }
    },
    async toBeInstanceOf(expected: Function): Promise<void> {
      const error = await settle();
      const pass = error instanceof expected;
      if (negated === pass) {
        fail(
          `${negated ? "expected NOT" : "expected"} the rejection to be an instance of ${expected.name}, got ${show(error)}`,
        );
      }
    },
  };
}

export function expect(actual: unknown) {
  return {
    ...matchers(actual, false),
    not: matchers(actual, true),
    rejects: rejects(actual, false),
  };
}
