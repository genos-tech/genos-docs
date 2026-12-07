# 02. Access control

> **DRAFT, not approved** (MIP-2274, updated 2026-11-29). Owner: Ken. Next review: 2027-11-24.
> Index: [`README.md`](README.md). Evidence: [`../operations/AUTH_SECURITY_PLAN.md`](../operations/AUTH_SECURITY_PLAN.md),
> [`../operations/ASSET_INVENTORY.md`](../operations/ASSET_INVENTORY.md),
> [`../operations/ACL_AUDIT.md`](../operations/ACL_AUDIT.md).

## 1. Rule

Access is granted by need, to a named identity, with the least privilege that
does the job, and removed when the need ends. Shared accounts are not used
between people; AI agents use Ken's own logins (gap, policy 01 §5).

## 2. Customers' access to Genos data

- Identity: email and password, Google or GitHub sign-in. Sessions are JWTs
  bound to the password hash: a password change or reset ends every session,
  API key and connection of that user.
- Access token life 30 minutes by default (`ACCESS_TOKEN_LIFETIME_MINUTES`),
  renewed by the browser before it expires; refresh token 7 days, rotated and
  blacklisted; reusing a rotated one outside a 30-second grace window revokes
  the whole family; sign-out revokes it too. Open real-time connections are
  dropped when a login ends.
- Authorization: team, project, chat, note and task scope checks
  (`scope_guards` and named helpers). CI fails a routed API view that declares no
  access check. It cannot prove the check is applied to the right id; per-endpoint
  cross-tenant tests and the 2026-11-24 local red-team cover that.
- API keys (`gnos_…`): created by the user, stored as SHA-256 hashes, default
  life 90 days, valid only on the public API and MCP, scoped to the owner's
  access in one team. The owner or the team owner revokes them.
- AI apps (claude.ai, ChatGPT) connect by OAuth with PKCE (S256), one resource
  per token, hashed tokens; a refresh-token reuse ends the chain.
- Django admin is disabled. Operator endpoints sit behind tokens and every
  `operator_cutoff` action writes an audit row.

## 3. Staff and operator access (Ken and agents)

- Ken is the only human with production access: Railway, GitHub org, Cloudflare,
  Stripe, Resend, model vendors. The list with owner and data held is
  [`../operations/ASSET_INVENTORY.md`](../operations/ASSET_INVENTORY.md) §5.
- **MFA is required on every console.** The recorded state is `TBD (operator)`
  for each account: filling it in is an open task (MIP-2280, MIP-771).
  Passkey or hardware key preferred; TOTP acceptable; SMS only if named as such.
- AI agents hold what the machine they run on holds (the `railway` and `gh`
  CLIs, a Genos MCP key). They are told, in every brief, to use read-only access
  to production, never to print a secret, and to ask Ken before any
  production write.
- Any member of the Railway project reads every variable of every service.
  Therefore the Railway member list must be exactly the people who may read
  every secret (today: Ken only; verify in the console, MIP-2280).
- Access reviews: once a quarter Ken lists the members of Railway, the GitHub
  org, Cloudflare, Stripe, Resend and each model vendor, the active `gnos_`
  keys and OAuth app grants of his own account, and removes what is not
  needed. Result: a dated comment on the review task (evidence by MIP-2276).
- Joiners and leavers: no employees today. A new person gets named accounts
  (never a shared login), the minimum role, MFA before first use, and an
  entry in the asset inventory; a leaver's access is removed the same day and
  every secret they could read is rotated (policy 04 §5).

## 4. Authentication rules

- Passwords: Django's validators apply at signup and reset, and a password
  found in a known breach is refused (Have I Been Pwned, on in production since
  2026-11-24; the check fails open if the service is down).
- Sign-in is throttled per IP (20/min, 300/h), failing closed if Redis is
  unreachable, and per account (backoff after 5 failures in an hour, the same
  answer for an unknown address). Many failing accounts at once raise
  `alert.signin_spray`.
- Two-step verification (authenticator app, with recovery codes) is **optional**
  for members, for password sign-in only; Google and GitHub sign-ins rely on
  the provider. A lost-device reset follows
  [`../operations/MFA_LOST_DEVICE_RUNBOOK.md`](../operations/MFA_LOST_DEVICE_RUNBOOK.md).
- Passkeys (WebAuthn, user verification required) are **on in production since
  2026-12-07** (switch `PASSKEYS_ENABLED`). They are an optional sign-in method and,
  with two-step verification on, an alternative second step; the owner is emailed
  when one is added, removed or paused; a password reset pauses those added in the
  previous 7 days
  ([`../operations/AUTH_SECURITY_PLAN.md`](../operations/AUTH_SECURITY_PLAN.md)
  §4.8).
- Creating an API key, webhook or AI-app connection asks for the password or a
  passkey again and emails the owner.
- A burst of refused requests, or an unusually high read rate, pauses the API
  key or AI-app connection (since 2026-12-06). Its owner re-enables it with the
  password or a passkey. An account with no password is asked, for this and for
  creating one, for a passkey or a provider sign-in under 5 minutes old.
- **Gap:** nothing requires two-step verification of team owners or admins.
- **Gap:** no human check (CAPTCHA) on the sign-in forms (MIP-2294).

## 5. Production data access

Reading production is read-only and counts only: a query inside
`SET TRANSACTION READ ONLY`, never names, emails or titles; no ingestion or
chunker run in the production web container (an earlier dry run
out-of-memory-killed the backend for about a minute). Writes, `--apply`
repairs and switch flips need Ken's explicit go and are recorded in the
task. Production records each command, shell and inline script as a security
event (MIP-2260), not what was typed inside it, so the task comment stays the
record of what was changed.

## 6. Known gaps

| Gap | Task |
| --- | --- |
| One shared HMAC signs sessions, so a service that holds it can mint one. RS256 support is merged; the key switch is not done | MIP-2243 |
| Console MFA and member lists not recorded per account | MIP-771, MIP-2280 |
| GitHub organisation does not require 2FA | MIP-2272 |
| What is typed inside an operator shell, and direct database access, are not recorded | MIP-2260 |
