// test/paper.test.ts
//
// Paper tickets typed in after an outage (POST /orders/paper).
// Runs against a real Postgres (TEST_DATABASE_URL).

import { after, before, beforeEach, describe, test } from "node:test";
import assert from "node:assert/strict";
import type { Pool } from "pg";
import { HttpError } from "../src/errors";
import * as orders from "../src/services/orders.service";
import { createPaperBatch } from "../src/services/paper.service";
import { parsePaperBatch, type PaperBatchInput } from "../src/validation";
import { Branches, freshDb, ids, seed, skipDb, testPool } from "./helpers";

const TZ = "Africa/Addis_Ababa";

const lid = (n: number) => `aaaaaaaa-aaaa-4aaa-8aaa-${String(n).padStart(12, "0")}`;

/** YYYY-MM-DD in Addis Ababa, `back` days before today. */
async function addisDay(pool: Pool, back: number): Promise<string> {
  const { rows } = await pool.query(
    `SELECT to_char((now() AT TIME ZONE $1)::date - $2::int, 'YYYY-MM-DD') AS d`,
    [TZ, back],
  );
  return rows[0].d;
}

function batch(day: string, over: Partial<PaperBatchInput> = {}): PaperBatchInput {
  return {
    day,
    created_by: ids.cashier,
    device_id: "tablet-1",
    tickets: [
      {
        local_id: lid(1),
        waiter_id: ids.waiter,
        items: [{ menu_item_id: ids.tea, quantity: 3, comment: null }],
      },
      {
        local_id: lid(2),
        waiter_id: ids.waiter,
        items: [
          { menu_item_id: ids.tea, quantity: 1, comment: null },
          { menu_item_id: ids.coffee, quantity: 2, comment: null },
        ],
      },
    ],
    ...over,
  };
}

describe("paper tickets", { skip: skipDb }, () => {
  let pool: Pool;
  let branch: Branches;

  before(async () => {
    pool = testPool();
    await freshDb(pool);
  });
  after(async () => {
    await pool?.end();
  });
  beforeEach(async () => {
    await pool.query(
      `TRUNCATE order_items, orders, waiters, branch_menu_items, menu_items, categories, users CASCADE`,
    );
    branch = await seed(pool);
  });

  test("a day's tickets are saved on that day, at menu prices, marked as paper", async () => {
    const day = await addisDay(pool, 3);
    const res = await createPaperBatch(pool, branch.main, batch(day), TZ);

    // tea 0.10, coffee 0.20 at Main: 3×0.10 + (0.10 + 2×0.20)
    assert.deepEqual(res, { day, created: 2, duplicates: 0, total: "0.80" });

    const saved = await orders.listOrdersByDay(pool, branch.main, day, false, TZ);
    assert.equal(saved.length, 2);
    for (const { order, items } of saved) {
      assert.equal(order.source, "paper");
      assert.equal(order.status, "completed");
      assert.equal(order.waiter_name, "Abebe");
      for (const it of items) {
        assert.equal(String(it.created_at), String(order.created_at));
      }
    }
    // Entered order is kept: the first ticket is the older one.
    const byTime = [...saved].sort(
      (a, b) => +new Date(String(a.order.created_at)) - +new Date(String(b.order.created_at)),
    );
    assert.deepEqual(
      byTime.map((o) => o.order.total_amount),
      ["0.30", "0.50"],
    );

    // Nothing landed on any other day.
    for (const other of [await addisDay(pool, 2), await addisDay(pool, 4)]) {
      assert.equal(
        (await orders.listOrdersByDay(pool, branch.main, other, false, TZ)).length,
        0,
      );
    }
  });

  test("submitting the same tickets again does not save them twice", async () => {
    const day = await addisDay(pool, 1);
    await createPaperBatch(pool, branch.main, batch(day), TZ);
    const again = await createPaperBatch(pool, branch.main, batch(day), TZ);

    assert.equal(again.created, 0);
    assert.equal(again.duplicates, 2);
    const { rows } = await pool.query(`SELECT count(*)::int AS n FROM orders`);
    assert.equal(rows[0].n, 2);
  });

  test("one bad ticket rejects the whole batch, names the ticket, and saves nothing", async () => {
    const day = await addisDay(pool, 1);
    const b = batch(day);
    b.tickets.push({
      local_id: lid(3),
      waiter_id: ids.waiter,
      items: [{ menu_item_id: ids.offMenu, quantity: 1, comment: null }],
    });

    await assert.rejects(
      createPaperBatch(pool, branch.main, b, TZ),
      (err: unknown) =>
        err instanceof HttpError && err.status === 400 && /^Ticket 3:/.test(err.message),
    );
    const { rows } = await pool.query(
      `SELECT (SELECT count(*) FROM orders)::int AS o, (SELECT count(*) FROM order_items)::int AS i`,
    );
    assert.deepEqual(rows[0], { o: 0, i: 0 });
  });

  test("a waiter from another branch is rejected", async () => {
    const day = await addisDay(pool, 1);
    const b = batch(day);
    b.tickets[1].waiter_id = ids.otherWaiter;
    await assert.rejects(
      createPaperBatch(pool, branch.main, b, TZ),
      (err: unknown) => err instanceof HttpError && /^Ticket 2: .*branch/.test(err.message),
    );
  });

  test("future dates and dates too far back are refused", async () => {
    await assert.rejects(
      createPaperBatch(pool, branch.main, batch(await addisDay(pool, -1)), TZ),
      (err: unknown) => err instanceof HttpError && /future/.test(err.message),
    );
    await assert.rejects(
      createPaperBatch(pool, branch.main, batch(await addisDay(pool, 91)), TZ),
      (err: unknown) => err instanceof HttpError && /90 days/.test(err.message),
    );
    await createPaperBatch(pool, branch.main, batch(await addisDay(pool, 90)), TZ);
  });

  test("tickets for today are dated today and never in the future", async () => {
    const day = await addisDay(pool, 0);
    await createPaperBatch(pool, branch.main, batch(day), TZ);

    const { rows } = await pool.query(
      `SELECT bool_and(created_at <= now() AT TIME ZONE 'UTC') AS not_future
       FROM orders`,
    );
    assert.equal(rows[0].not_future, true);
    assert.equal(
      (await orders.listOrdersByDay(pool, branch.main, day, false, TZ)).length,
      2,
    );
  });

  test("live POS orders are still marked as pos and dated now", async () => {
    const { order } = await orders.createOrder(pool, branch.main, {
      waiter_id: ids.waiter,
      created_by: ids.cashier,
      serving_mode: "individual",
      device_id: null,
      local_id: null,
      items: [{ menu_item_id: ids.tea, quantity: 1, comment: null }],
    });
    assert.equal(order.source, "pos");
    const { rows } = await pool.query(
      `SELECT abs(extract(epoch FROM (created_at - (now() AT TIME ZONE 'UTC')))) AS drift
       FROM orders WHERE id = $1`,
      [order.id],
    );
    assert.ok(Number(rows[0].drift) < 60);
  });
});

describe("parsePaperBatch", () => {
  const ticket = (n: number) => ({
    local_id: lid(n),
    waiter_id: ids.waiter,
    items: [{ menu_item_id: ids.tea, quantity: 2 }],
  });

  test("accepts a valid batch", () => {
    const b = parsePaperBatch({
      day: "2026-12-16",
      created_by: ids.cashier,
      tickets: [ticket(1), ticket(2)],
    });
    assert.equal(b.tickets.length, 2);
    assert.deepEqual(b.tickets[0].items, [
      { menu_item_id: ids.tea, quantity: 2, comment: null },
    ]);
  });

  test("refuses a bad day, no tickets, a repeated ticket id or a bad quantity", () => {
    const bad = (body: unknown, re: RegExp) =>
      assert.throws(
        () => parsePaperBatch(body),
        (err: unknown) => err instanceof HttpError && err.status === 400 && re.test(err.message),
      );
    const base = { day: "2026-12-16", created_by: ids.cashier };
    bad({ ...base, day: "2026-02-30" }, /day/);
    bad({ ...base, tickets: [] }, /at least one ticket/);
    bad({ ...base, tickets: [ticket(1), ticket(1)] }, /^Ticket 2: local_id is used twice/);
    bad(
      { ...base, tickets: [ticket(1), { ...ticket(2), items: [{ menu_item_id: ids.tea, quantity: 0 }] }] },
      /^Ticket 2: .*quantity/,
    );
    bad({ ...base, tickets: [{ ...ticket(1), local_id: undefined }] }, /^Ticket 1: local_id/);
  });
});
