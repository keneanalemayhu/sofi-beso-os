// src/services/paper.service.ts
//
// Paper tickets typed in after an outage ("dumping mode"). A whole day's
// tickets arrive in one request and are saved in one transaction: all of
// them, or none. Each ticket becomes a normal order (same menu prices, same
// waiter checks) dated on the chosen business day and marked source='paper'.

import type { Pool, PoolClient } from "pg";
import { BUSINESS_TZ } from "../config";
import { HttpError } from "../errors";
import type { PaperBatchInput } from "../validation";
import { createOrder } from "./orders.service";

/** How far back tickets may be dated. */
export const PAPER_MAX_DAYS_BACK = 90;

export type PaperBatchResult = {
  day: string;
  created: number;
  duplicates: number;
  total: string;
};

/**
 * Timestamps for `count` tickets on `day`: one second apart, ending at noon
 * of that day (business time zone), or at the current moment when that is
 * earlier, and never before the day starts. Returned as UTC text so no
 * JavaScript date conversion touches them.
 */
async function ticketTimes(
  db: PoolClient,
  day: string,
  count: number,
  tz: string,
): Promise<string[]> {
  const { rows } = await db.query<{ at: string }>(
    `WITH bounds AS (
       SELECT ($1::date::timestamp AT TIME ZONE $2::text AT TIME ZONE 'UTC') AS day_start,
              (($1::date + time '12:00') AT TIME ZONE $2::text AT TIME ZONE 'UTC') AS noon
     )
     SELECT to_char(
              GREATEST(
                b.day_start,
                LEAST(b.noon, now() AT TIME ZONE 'UTC') - make_interval(secs => $3 - g.i)
              ),
              'YYYY-MM-DD HH24:MI:SS.US') AS at
     FROM bounds b, generate_series(0, $3 - 1) AS g(i)
     ORDER BY g.i`,
    [day, tz, count],
  );
  return rows.map((r) => r.at);
}

export async function createPaperBatch(
  pool: Pool,
  branchId: string,
  input: PaperBatchInput,
  tz = BUSINESS_TZ,
): Promise<PaperBatchResult> {
  const client = await pool.connect();
  try {
    await client.query("BEGIN");

    const { rows } = await client.query<{ ok: boolean; future: boolean }>(
      `SELECT $1::date >= (now() AT TIME ZONE $2::text)::date - $3::int AS ok,
              $1::date >  (now() AT TIME ZONE $2::text)::date          AS future`,
      [input.day, tz, PAPER_MAX_DAYS_BACK],
    );
    if (rows[0].future) {
      throw new HttpError(400, "The date cannot be in the future");
    }
    if (!rows[0].ok) {
      throw new HttpError(
        400,
        `The date can be at most ${PAPER_MAX_DAYS_BACK} days back`,
      );
    }

    const times = await ticketTimes(client, input.day, input.tickets.length, tz);

    let created = 0;
    let duplicates = 0;
    let total = 0;
    for (const [i, ticket] of input.tickets.entries()) {
      try {
        const res = await createOrder(
          client,
          branchId,
          {
            waiter_id: ticket.waiter_id,
            created_by: input.created_by,
            serving_mode: "individual",
            device_id: input.device_id,
            local_id: ticket.local_id,
            items: ticket.items,
          },
          { at: times[i], source: "paper" },
        );
        if (res.duplicate) duplicates++;
        else created++;
        // Cents, so the sum is exact.
        total += Math.round(Number(res.order.total_amount) * 100);
      } catch (err) {
        if (err instanceof HttpError) {
          throw new HttpError(err.status, `Ticket ${i + 1}: ${err.message}`);
        }
        throw err;
      }
    }

    await client.query("COMMIT");
    return { day: input.day, created, duplicates, total: (total / 100).toFixed(2) };
  } catch (err) {
    await client.query("ROLLBACK").catch(() => {});
    throw err;
  } finally {
    client.release();
  }
}
