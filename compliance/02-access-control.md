# 02. Access control

> **DRAFT, not approved** (MIP-2274). Owner: Ken. Next review: 2027-11-24.
> Index: [`README.md`](README.md). Evidence: [`../operations/AUTH_SECURITY_PLAN.md`](../operations/AUTH_SECURITY_PLAN.md),
> [`../operations/ASSET_INVENTORY.md`](../operations/ASSET_INVENTORY.md),
> [`../operations/ACL_AUDIT.md`](../operations/ACL_AUDIT.md).

## 1. Rule

Access is granted by need, to a named identity, with the least privilege that
does the job, and removed when the need ends. Shared accounts are not used.

## 2. Customers' access to Genos data

- Identity: email and password, Google or GitHub sign-in. Sessions are JWTs
  bound to the password hash: a password change or reset ends every session,
  API key and connection of that user.
- Access token life 24 hours; refresh token 7 days, rotated and blacklisted;
  sign-out revokes the token family.
- Authorization: every route is protected by `scope_guards` (team, project,
  chat, note, task scope). A CI guard fails any route without one. The ACL
  audit of 208 endpoints is closed.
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

- Passwords: Django's validators apply on reset. **Gap:** signup does not run
  them yet and applies only `min_length=8` (MIP-2238).
- Sign-in is throttled per IP (20/min, 300/h), failing closed if Redis is
  unreachable. **Gap:** no per-account limit or spray alert (MIP-2237).
- **Gap:** no user 2FA in Genos itself (MIP-2239).
- **Gap:** an API key or webhook created from a stolen session survives the
  victim's reset in some cases and needs no password re-entry (MIP-2240).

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

MIP-2239 (user 2FA), MIP-2237 (throttle), MIP-2238 (signup passwords),
MIP-2240 (footholds), MIP-2241 (open sockets), MIP-2242 (24 h token),
MIP-2243 (one shared HMAC), MIP-2280 (console MFA), MIP-2260 (shell content is not recorded),
MIP-2231 (PII keyring present in the frontend build environment).
