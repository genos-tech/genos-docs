# Currency

Genos is built to be sold in more than one currency. This is the map of
where currency lives, and — more usefully — where it deliberately does
**not**.

*Last verified against the code: 2026-07-26.*

---

## The one rule

> **Cost is USD. Prices are per-currency. Credits are neither.**

Three money concepts that look alike and behave nothing alike. Almost
every mistake in this area comes from treating them as one thing.

| | Concept | Denominated in | Converted? |
| --- | --- | --- | --- |
| 1 | What providers charge **us** | **USD** — they invoice in dollars | Only for reading |
| 2 | What a **credit** costs | **USD**, internal, never shown | **Never** |
| 3 | What a **customer pays** | Their currency | **Never** — declared per currency |

Note rows 2 and 3 both say *never*, for opposite reasons. Credits carry
no conversion because they must mean the same thing everywhere.
Subscription prices carry none because each one is a round number a
human chose for that market.

---

## 1. Cost: USD base

Every provider — Anthropic, OpenAI, Google, Tavily, Cohere — invoices in
USD. So USD is the base unit of the cost system, and the figures we
reconcile against an invoice need no conversion at all.

- Prices in `apis/llm_models.yaml` are USD per 1M tokens.
- Every stored money column is **micro-USD** (`1e-6 USD`), integer.
  Never float: this ledger has to reconcile months later, and float sums
  drift without bound.
- `origin/search_engine/money.py` is the only place currency knowledge
  lives.

### Reading in another currency

```bash
ai_credit_report --currency jpy    # or eur, gbp
```

Conversion uses **pinned** rates from `rate_card.display_fx_per_usd`,
and the command **refuses** a currency with no pinned rate rather than
inventing one. A report whose historical totals drift with today's
exchange rate reconciles against nothing.

**Conversion never reaches storage.** A converted number in the ledger
silently restates itself the next time the rate table moves.

### Why display rates are outside the fingerprint

The rate-card fingerprint covers exactly what can change a **stored**
number. `fx_jpy_per_usd` is written onto every spend row, so it *is*
fingerprinted. `display_fx_per_usd` converts nothing that gets stored,
so it is **not** — otherwise adding a currency to read a report in would
split the cost ledger into two incomparable regimes for no change in any
number. Both directions are pinned by tests in `test_money.py`.

---

## 2. Credits: USD, and no FX at all

`1 credit = $0.10 of eligible direct AI cost` (`apis/credit_policy.yaml`).

This used to be `¥15`, and the math ran
`usd → (×150) jpy → (÷15) credits`. Two conversions where zero are
needed — and the exchange rate was **baked into every posted charge**,
so what a credit *meant* drifted with the yen. Fine for a yen-only
product; a defect for a global one.

The re-denomination was **exact**: ¥15 at the pinned ¥150/$ is $0.10,
and the ceilings ¥150/600/1500/3000 are $1/4/10/20. No balance moved and
no number changed. It was done while the ledger held ~0 charges, which
is the cheapest that will ever be — entitlements and policy are
fingerprinted, so re-denominating after real usage accumulates splits
the data into two regimes you cannot compare.

There is a test asserting the credit policy carries **no rate field at
all** — the structural version of "FX is not in this path".

Customers are shown **credits, and only credits**. A test asserts the
refusal message contains no `¥`. See
[`ai_usage_metering/AI_CREDIT_MODEL_AS_BUILT.md`](./ai_usage_metering/AI_CREDIT_MODEL_AS_BUILT.md).

---

## 3. Subscription prices: declared, never converted

**This is the one place the "USD base, convert for display" rule does
not apply.**

`$9` and `¥1,200` are both deliberate round numbers, chosen to read well
in their own market. Neither is the other one times an exchange rate.
Converting would advertise **¥1,847/month** and move it every time the
market did, which is why no SaaS does it.

### Configuring a new currency

1. Create the Stripe Prices, one per plan, in that currency.
2. Add them to `STRIPE_PRICES_BY_CURRENCY`:

```json
{
  "usd": { "core": "price_...", "pro": "price_...", "max": "price_..." },
  "eur": { "core": "price_...", "pro": "price_..." }
}
```

3. That is all. `supported_currencies()` is **derived** from what is
   configured, so a currency cannot appear on the pricing page before
   its prices exist — no upgrade button leading to a dead end.

**Credit packs follow the same rule with their own variable** —
`STRIPE_CREDIT_PACK_PRICES`, same JSON shape keyed by pack id
(`pack_100` / `pack_50` / `pack_10`). Deliberately a *separate* map:
`tier_for_price` reverse-scans the subscription prices to decide which
plan a paid price represents, and a pack price reachable from it would
make buying credits grant a subscription. A pack unpriced in a currency
is simply not offered there, exactly like a plan.

`STRIPE_DEFAULT_CURRENCY` (default `jpy`) names the currency the plain
`STRIPE_PRICE_CORE`/`_PRO`/`_MAX` variables are denominated in.

### Partial coverage is fine

A plan priced in yen but not yet in euros is simply **not offered** to a
euro buyer. `purchasable_plans(currency)` filters, and checkout refuses
loudly and names the currency rather than falling back to the default —
a silent fallback would bill a euro buyer in yen.

### Two traps

- **`tier_for_price` must check every currency.** A euro subscriber's
  renewal carries the euro price id; if only the default resolved, every
  renewal outside Japan would log "unmapped price" and quietly stop
  maintaining that customer's tier.
- **Stripe cannot change a subscription's currency.** The portal
  "update" flow resolves the target price in the currency the subscriber
  **already pays in**, read off their subscription — not the default.

### How the buyer's currency is chosen

Explicit `?currency=` wins. Otherwise the client infers one from the
browser's **IANA time zone** (`Asia/Tokyo` → JPY, everything else →
USD) and sends it; the server falls back to its default for anything it
has no prices for.

**Geography, not language.** An earlier version derived this from
LOCALE, which is wrong for currency specifically: plenty of people in
Japan run their tools in English, and they were shown dollars for a
product they would be billed for in yen. Language is what someone chose
to *read* in; currency is about which market they are *buying* in, and
that is a question about where they are.

Time zone rather than the Geolocation API or a server-side IP lookup:
no permission prompt (a pricing page asking for your location is its own
problem), no network call, no GeoIP dependency. `Intl` is already in
the browser.

Its limits, stated rather than discovered: a traveller and a VPN user
get their *apparent* location. Both are display-only and both are one
click from corrected — which is why the picker matters more than the
guess does. **Nothing inferred here touches billing currency**, which is
fixed at checkout and read off the subscription thereafter.

Adding a market is one line in `ZONE_CURRENCY` plus its Stripe prices.
A zone mapped to a currency with no prices degrades to the default
rather than producing a dead checkout.

---

## 4. Display

The server sends an amount and a currency code; the client formats with
`Intl.NumberFormat`, which knows more about symbol placement, grouping
and RTL than any table we would write.

`src/utils/currency.ts` is the single implementation. There were two,
each with its own three-entry zero-decimal list — and a currency missing
from that list renders **100× too small** ("¥12" for a ¥1,200 plan),
which only surfaces in the market you just launched in.

**Zero-decimal currencies** (JPY, KRW, VND, …) are stored whole by
Stripe: ¥1,200 is `1200`, not `120000`. The set is mirrored in
`money.py` and `currency.ts` because both answer the same question about
the same number.

---

## 5. Known gaps

- **Legal-page prices are hardcoded in yen** (`src/lp/LegalPage.tsx`).
  That is Japanese 特商法 disclosure copy, where stating a price is a
  compliance requirement — changing it is a legal decision, not a
  refactor. It will need a per-jurisdiction answer before launching
  elsewhere.
- **No stored per-customer currency preference.** A returning visitor
  re-picks (or gets the default). Their *subscription* currency is
  correct regardless, because it is read off Stripe.
- **Display FX rates are pinned by hand.** Fine for reading reports —
  the alternative drifts — but they go stale, and nothing warns.
- **Tax.** `STRIPE_AUTOMATIC_TAX` exists but VAT/GST registration per
  jurisdiction is a business step, not a code one.

---

**Related:** [`ai_usage_metering/AI_CREDIT_MODEL_AS_BUILT.md`](./ai_usage_metering/AI_CREDIT_MODEL_AS_BUILT.md)
· [`ai_usage_metering/AI_COST_METER.md`](./ai_usage_metering/AI_COST_METER.md)
· [`SUBSCRIPTION_TIERS.md`](./SUBSCRIPTION_TIERS.md)
· [`RAILWAY_DEPLOY.md`](./RAILWAY_DEPLOY.md)
