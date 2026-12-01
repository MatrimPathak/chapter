import { describe, expect, it } from "vitest";

import { SharedBudget } from "./rateLimiter";
import { MemoryCatalogStore } from "./store";

describe("SharedBudget", () => {
  function shared(store: MemoryCatalogStore, clock: () => number) {
    return new SharedBudget(
      (wanted) => store.takeShared("hardcover", 10, wanted, new Date(clock())),
      3,
      10_000,
      clock,
    );
  }

  it("never grants more than the limit per minute across instances", async () => {
    const store = new MemoryCatalogStore();
    const t = 0;
    const a = shared(store, () => t);
    const b = shared(store, () => t);
    let granted = 0;
    for (let i = 0; i < 20; i++) {
      if (await a.tryTake()) granted++;
      if (await b.tryTake()) granted++;
    }
    expect(granted).toBe(10);
  });

  it("refills over time", async () => {
    const store = new MemoryCatalogStore();
    let t = 0;
    const a = shared(store, () => t);
    while (await a.tryTake());
    t = 30_001; // half a minute: 5 more tokens at 10 a minute
    let granted = 0;
    while (await a.tryTake()) granted++;
    expect(granted).toBe(5);
  });

  it("lets leased tokens expire so an idle instance can't hoard them", async () => {
    let t = 0;
    let takes = 0;
    const budget = new SharedBudget(
      async (wanted) => {
        takes++;
        return wanted;
      },
      3,
      10_000,
      () => t,
    );
    expect(await budget.tryTake()).toBe(true); // leases 3, uses 1
    expect(await budget.tryTake()).toBe(true); // from the lease
    expect(takes).toBe(1);
    t = 10_000; // the last leased token has expired
    expect(await budget.tryTake()).toBe(true);
    expect(takes).toBe(2);
  });

  it("shares one refill between concurrent callers", async () => {
    let takes = 0;
    const budget = new SharedBudget(async (wanted) => {
      takes++;
      await Promise.resolve();
      return wanted;
    }, 3);
    const results = await Promise.all([
      budget.tryTake(),
      budget.tryTake(),
      budget.tryTake(),
    ]);
    expect(results).toEqual([true, true, true]);
    expect(takes).toBe(1);
  });

  it("refuses when the shared bucket can't be reached", async () => {
    const budget = new SharedBudget(() =>
      Promise.reject(new Error("firestore down")),
    );
    expect(await budget.tryTake()).toBe(false);
  });
});
