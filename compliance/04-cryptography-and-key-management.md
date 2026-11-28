# 04. Cryptography and key management

> **DRAFT, not approved** (MIP-2274, updated 2026-11-29). Owner: Ken. Next review: 2027-11-24.
> Index: [`README.md`](README.md). Evidence: [`../operations/SECRETS_INVENTORY.md`](../operations/SECRETS_INVENTORY.md),
> [`../operations/EDGE_TLS_POLICY.md`](../operations/EDGE_TLS_POLICY.md),
> [`../operations/ENVELOPE_ENCRYPTION_BYOK_RESEARCH.md`](../operations/ENVELOPE_ENCRYPTION_BYOK_RESEARCH.md),
> `genos-api/apis/settings.py` (boot checks).

## 1. Rule

Use well-known algorithms from maintained libraries, never home-made ones.
Keep key material only in Railway variables (or the vendor's console), name
an owner and a rotation record for every key, and rotate on a schedule and
after any suspected exposure.

## 2. What is protected, and how

| Data | Protection | Where |
| --- | --- | --- |
| Data in transit, public hosts | TLS; HSTS with subdomains; strict CSP | [`../operations/EDGE_TLS_POLICY.md`](../operations/EDGE_TLS_POLICY.md) |
| Internal traffic between services | Railway private network; shared secrets sign internal calls (`COLLAB_INTERNAL_SECRET`, `SOCKETS_INTERNAL_SECRET`) | SECRETS_INVENTORY |
| Identity and profile PII (email, location, about me), connected-account tokens, webhook secrets, invited emails | Fernet (AES-128-CBC with HMAC-SHA256) in the application, key list `FIELD_ENCRYPTION_KEYS` (first key encrypts, all decrypt, so a key can be rotated without downtime) | `genos-api` |
| Email lookups | HMAC blind index, keys `BLIND_INDEX_KEYS` | `genos-api` |
| Passwords, reset and verification tokens | Salted password hash (Django's auth framework); reset and verify tokens 256-bit and stored hashed | `genos-api` |
| API keys, OAuth tokens | SHA-256 hash; the plaintext is shown once | `genos-api` |
| Sessions | HMAC-signed JWT (`JWT_SECRET_KEY`), bound to the password hash. RS256 signing is built and not switched on (MIP-2243) | `genos-api` |
| Two-step verification secrets | Encrypted in the application; recovery codes stored hashed | `genos-api` |
| Customer content (messages, tasks, notes, AI history, collab documents) | **Not encrypted by the application.** Relies on Railway's encryption at rest, which Railway's documentation states as AES-256 for volumes and backups (read 2026-11-24). This is the vendor's statement; its audit report has not been read | [`../operations/RAILWAY_ATTESTATION_REQUEST.md`](../operations/RAILWAY_ATTESTATION_REQUEST.md) |
| Backups | Railway's own, inside Railway | policy 10 |

The server refuses to boot in production without valid `FIELD_ENCRYPTION_KEYS`
and `BLIND_INDEX_KEYS`, with a duplicate key, or with development keys.

## 3. Key rules

- Generated from a cryptographically secure source (Fernet keys with
  `Fernet.generate_key()`; HMAC keys 32 random bytes). Never derived from a
  password or reused between purposes: `JWT_SECRET_KEY`,
  `COLLAB_INTERNAL_SECRET` and `SOCKETS_INTERNAL_SECRET` differ.
- Stored only as Railway variables (or in the vendor console). Never in a repo,
  a ticket, a log, a PR body or an agent transcript. Documents name them, never
  print them. The `gitleaks` scan fails a pull request that contains one (blocking only in
  genos-api and genos-frontend).
- The **secrets inventory** lists every one: name, services, owner, last
  rotation, and what a rotation breaks. An "Unknown" rotation date counts as
  never rotated.
- Public by design: `VITE_POSTHOG_KEY` and the VAPID public key. Anything else
  in the frontend build environment is a defect (MIP-2231).

## 4. Rotation schedule

| Key | Rule |
| --- | --- |
| `JWT_SECRET_KEY` | Yearly, and at once on exposure. Rotation signs everyone out |
| `FIELD_ENCRYPTION_KEYS`, `BLIND_INDEX_KEYS` | Yearly: add a new first key, re-encrypt (a data migration), then retire the old. At once on exposure |
| Database and Redis passwords | Yearly with the two-login method, no downtime ([`../operations/BACKUP_RESTORE.md`](../operations/BACKUP_RESTORE.md) §7) |
| Vendor API keys (Stripe, Resend, model vendors, GitHub, Google) | Yearly, at the issuer; on exposure at once |
| Internal shared secrets | Yearly, all services in the row at once |
| API keys of customers | Default life 90 days, set by the user |

**Current state is behind this rule:** after Railway's 2026-10-21 security
disclosure, containment is done (Ken, 2026-11-24) and `DATABASE_URL` was
rotated (2026-11-21); the JWT, field encryption, blind-index and vendor keys are
`Unknown` or `Never` in the inventory. This is the highest open risk
(MIP-791, MIP-733).

## 5. Exposure and offboarding

A leaked or exposed secret: revoke at the issuer first, set the new value on
every service in its row, redeploy together, update the inventory, and only
then touch the git history
([`../operations/SECRETS_INVENTORY.md`](../operations/SECRETS_INVENTORY.md),
*When a secret leaks*; policy 12). When a person who could read secrets
leaves, rotate every secret they could read.

## 6. Key recovery

Losing `FIELD_ENCRYPTION_KEYS` makes the encrypted columns unreadable. There is
no escrowed copy outside Railway today (MIP-773). A sealed, offline copy held
by Ken and, once one exists, a backup operator is the intended control.

## 7. Known gaps

Unrotated secrets (MIP-791, MIP-733); customer content not encrypted by the
application, and Railway's SOC 2 report not yet requested or read
([`../operations/RAILWAY_ATTESTATION_REQUEST.md`](../operations/RAILWAY_ATTESTATION_REQUEST.md));
no key escrow (MIP-773); the asymmetric signing switch (MIP-2243). The
variables that services never read were removed (checked by name 2026-11-27,
MIP-2470).
