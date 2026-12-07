# Business continuity: when the operator is not available

> **DRAFT, not approved** (MIP-2280, written 2026-12-07). Owner: the operator.
> This is the break-glass procedure behind
> [policy 11](11-business-continuity.md). It has **not been rehearsed**.
> It makes no commitment to customers and no availability promise.
> No recovery code, password or storage place is written here, and none may be
> added: this repository is public.

## 1. The accepted risk

Genos has **one operator and no second person**. Nobody else is meant to hold
access, and nobody else can rotate a secret, restore the database or take Genos
offline if the operator cannot be reached.

The operator accepted this on **2026-11-24**: there is no trusted backup person
today. The decision is looked at again **when someone joins**. It is recorded in
a Decision note on MIP-2280, and as R-24 in
[`RISK_REGISTER.md`](RISK_REGISTER.md).

Until then, an absence is covered only by what runs by itself: fail-closed boot,
throttles, key expiry and the alert emails
([`../operations/ALERTS.md`](../operations/ALERTS.md)). The alerts go to the
operator, so nobody acts on them during the absence.

## 2. Offline recovery codes

- The recovery codes for the accounts that control Genos are to be kept
  **offline**, apart from the services they open.
- They are never put in a repository, a ticket, a chat, a log or an AI agent
  session.
- This page does not say which accounts they cover or where they are.
- A recovery code usually replaces only the second sign-in step, not the
  password.

**Status: not confirmed.** The operator has not yet confirmed that the offline
copy exists (MIP-2280).

## 3. What a successor or counsel would do

For someone who takes over later. **Nobody is named today**, and who may legally
act on these accounts is `TBD (legal review)`. Do not start without that
authority. If the offline copy does not get you into an account, use that
provider's account recovery process.

The aim is to make Genos safe and keep the data, not to run it. Write down the
time and each step as you go, with no secret and no customer data in the text.

1. **Get into the accounts.** The email account first, because it resets the
   others, then in the order of
   [`../operations/INCIDENT_RESPONSE.md`](../operations/INCIDENT_RESPONSE.md)
   §4.3. The accounts are listed in
   [`../operations/ASSET_INVENTORY.md`](../operations/ASSET_INVENTORY.md).
2. **Keep the data.** Delete nothing. Keep the hosting, domain and other bills
   that hold the service and its data paid until counsel decides what happens to
   the data.
3. **Take Genos offline** if nobody can look after it, after agreeing it with
   counsel (INCIDENT_RESPONSE §6, the ordered service list). Do not use "Pause
   Project" there: it also stops the databases. Stopping the services does not
   by itself stop customer subscriptions in the payment provider, so decide with
   counsel what happens to billing.
4. **Cut off old access** (INCIDENT_RESPONSE §4.3), including the sessions and
   tokens held on the operator's machines and the API keys used by AI agents.
   **Then rotate secrets.** Read INCIDENT_RESPONSE §4 and
   [`../operations/SECRETS_INVENTORY.md`](../operations/SECRETS_INVENTORY.md)
   first. Do not touch the two encryption keyrings unless one may have leaked
   and someone who understands the steps does it: a mistake makes data
   unreadable.
5. **Tell customers** (INCIDENT_RESPONSE §7). Counsel approves the wording.
   Say only what has been checked. There is no ready-made way to email every
   user (INCIDENT_RESPONSE §7.3), so this needs someone who can run a script
   against the database.

## 4. Quarterly check

**Who:** the operator. **When:** every quarter; the proposed first date is in
[`REVIEW_CALENDAR.md`](REVIEW_CALENDAR.md).

1. The offline copy exists, can be read, and is still current (codes change when
   two-step verification is set up again).
2. The offline copy, with whatever else it relies on, would be enough to get into
   the accounts without the operator's usual devices.
3. Nothing from it has been put in a repository, ticket, chat or agent session.
4. The payment methods for hosting and the domain will not expire before the
   next check, and the domain renews.
5. The steps and links in §3 are still right.
6. Is there now someone who could be the second person? If so, take the decision
   in §1 again.

Record the run as a dated comment on the review's Genos task: what was checked
and the result, never a code or a place.

## 5. Known gaps

| Gap | Tracked |
| --- | --- |
| No second operator (accepted, §1) | MIP-2280 |
| Offline copy of the recovery codes not confirmed | MIP-2280 |
| No successor named, no legal authority arranged, no way for one to learn of this page | MIP-2280 |
| Procedure never rehearsed | MIP-2280 |
