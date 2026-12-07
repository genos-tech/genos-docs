# Auth & login security — assessment and plan

**Status (2026-11-29):** items 1 and 2 of §1.2 have shipped and item 3 is merged
but not switched on. The text below §1 is the 2026-07-28 assessment, kept as the
design record: read it as the state on that date.

| Item | Now |
| --- | --- |
| Password change or reset ends other sessions; OAuth-only accounts refuse a reset | Shipped (genos-api #207); a reset also ends API keys and connected AI apps |
| Two-step verification (§4) | Shipped as **opt-in** TOTP with recovery codes, for password sign-in only (MIP-2239). Team enforcement is not built (MIP-2292) |
| Logout leaves a working access token (§3.2) | Narrowed: access token 30 minutes by default, refresh-token reuse revokes the family, open sockets are dropped (MIP-2241, MIP-2242). An issued access token still works until it expires |
| Asymmetric signing (§3.3) | RS256 support merged (MIP-2243); production signs with HS256 by default and the switch is not recorded as done |
| Sign-in hardening | Per-account backoff, spray alert, password validators at signup, breached-password check (MIP-2237, MIP-2238); account enumeration closed (MIP-2232) |
| Enterprise SSO (§5) | Not built |

**Written:** 2026-07-28.
**Scope:** how users authenticate (genos-api) and how the other three services
trust that authentication. Not: authorization/ACL, which is a separate surface.

---

## 0. How to use this doc

1. **§1** — the answer, in short. Read this if you read nothing else.
2. **§2** — what the code actually does today, verified against the source.
3. **§3** — the three findings, worst first.
4. **§4** — 2FA: design, and the traps that make a wrong build worthless.
5. **§5** — Okta and enterprise SSO: what it really means, and when.
6. **§6** — build order and PR series.

**Repo conventions:** one branch + PR per change off `main`. Run tests inside
the docker container. ⚠️ Never run two `manage.py test` at once against
genos-api. None of this work touches `origin/search_engine/**`, so no billed
agent-evals on any of it.

---

## 1. The short answer

### 1.1 The headline

**2FA is not the first thing to fix.** There is a live defect that makes 2FA
partly cosmetic if shipped first:

> Resetting your password does not sign anyone else out.

An attacker holding a stolen session survives the victim's password reset. Not
for 24 hours — **indefinitely**, because refresh tokens rotate (§3.1). The
password reset is the action a compromised user takes *specifically* to evict an
attacker, and today it doesn't.

Fixing that is **one settings line** (§3.1). It should ship before anything else
in this doc, on its own, this week.

### 1.2 The recommended order

| # | Item | Effort | Why this rank |
| --- | --- | --- | --- |
| 1 | Session revocation on password change (§3.1) + refuse password reset on OAuth accounts (§3.4) | ~1 day incl. tests | The only two *live, exploitable* defects. Both API-only. **Shipped — api #207.** |
| 2 | TOTP 2FA, server-enforced | ~1 wk (api + fe) | The actual ask. Meaningful only after #1. |
| 3 | Asymmetric JWT signing (RS256) | ~2 days, coordinated deploy | genos-collab can currently *mint* tokens (§3.3). Hardening, not an active hole — it needs collab compromised first. |
| 4 | Org + verified domains → enterprise SSO | weeks | Blocked on a data model that doesn't exist. Do when a deal needs it. |

Okta is item **4**, and it is probably not what you think it is — see §5.

**If you only ever do one thing from this doc, item 1 is it** — those are the two
findings where an attacker gains something today. Everything below is either
reducing blast radius (3) or selling to enterprises (4).

### 1.3 Decisions I need from you

- **Does 2FA apply to Google/GitHub logins?** Google already MFA'd them. Most
  products enforce app-level TOTP on password login only and treat the IdP as
  sufficient. An enterprise buyer may demand otherwise. (§4.6)
- **Team-enforced 2FA in this phase, or user-opt-in only?** Enforcement needs a
  grace period and an admin escape hatch, which roughly doubles the work. (§4.7)
- **Is anyone actually asking for Okta?** If no named prospect has asked, §5 is
  a "later" and item 3 outranks it. (§5.4)

---

## 2. What we have today

Verified against source on 2026-07-28. Re-verify anything here that is more than
a week old.

### 2.1 The stack

- `djangorestframework-simplejwt`, **HS256**, symmetric secret from
  `JWT_SECRET_KEY` (`apis/settings.py:333-343`).
- Access token **24h**, refresh **7 days**, `ROTATE_REFRESH_TOKENS=True`,
  `BLACKLIST_AFTER_ROTATION=True` with the `token_blacklist` app installed.
- Access token returned in the JSON body (frontend holds it in memory);
  refresh token in an **HttpOnly** cookie, `Secure` + `SameSite=None` in prod
  (`auth_views.py:36-47`, `settings.py:442-443`).
- Three sign-in paths: email/password, Google OAuth, GitHub OAuth.

### 2.2 What is already good

Worth stating plainly, because the gaps below are narrow and the base is not bad:

- **Every anonymous auth endpoint is throttled** — sign-in has both a burst
  (20/min) and a sustained (300/hr) cap, so the slow-and-low variant is covered
  too. Signup, password reset, reset-confirm and resend-verification each have
  their own (`auth_views.py:75-116`).
- **Password reset tokens** are 256-bit random, stored **SHA-256 hashed**, single
  use, expiring; the request endpoint always returns 200 so it can't enumerate
  accounts (`auth_views.py:457-554`).
- **Email verification** gates password sign-in, and the check runs *before* a
  token is minted rather than in the UI. The `check_password` guard means the
  `email_not_verified` response can't be used to enumerate accounts either
  (`auth_views.py:218-241`). This is the correct shape — §4.2 asks for 2FA to
  copy it exactly.
- **Passwords** run Django's full validator chain on reset (`auth_views.py:537`).
- **CORS** is restricted to an explicit origin list in prod; `CORS_ALLOW_ALL_ORIGINS`
  is tied to `DEBUG`, which prod must explicitly turn off (`settings.py:113-132`).
  With `CORS_ALLOW_CREDENTIALS=True` and a `SameSite=None` refresh cookie, this
  is load-bearing — it is the only thing stopping any site on the internet from
  driving a credentialed refresh.
- **Transport**: HSTS 1yr, `SECURE_PROXY_SSL_HEADER`, nosniff, `Referrer-Policy:
  same-origin` (`settings.py:401-430`).
- **Prod boot refuses the dev fallback signing keys** (`settings.py:346`).
- **OAuth tokens are Fernet-encrypted** at rest, and multi-account Google (api
  #205) correctly separates "login identity" from "API connection" — connecting
  a calendar account does **not** make it a login credential.

### 2.3 What invalidates a token today

| Event | Access token (24h) | Refresh token (7d) |
| --- | --- | --- |
| Logout | ❌ stays valid | ✅ blacklisted |
| **Password reset** | ❌ stays valid | ❌ **stays valid** |
| `is_active = False` | ✅ immediate | ✅ immediate |
| Natural expiry | ✅ | ✅ |

The only `.blacklist()` call in the codebase is `auth_views.py:425`, and it acts
on the single refresh token presented in the cookie.

⚠️ **PR 1 turns the password-reset row green. It does not turn the logout row
green** — it only shrinks that gap from 24h to the new access-token lifetime.
Closing it needs `sessions_valid_from` (§3.1, §3.2). Don't read "revocation is
handled" off the first row alone.

`is_active` works on every request because simplejwt's `get_user` re-reads the
user row and checks it. **That is the important structural fact for §3.1**: we
already pay for a DB read of the user on every authenticated request, so adding
a revocation check to that same row costs nothing extra.

---

## 3. The findings

### 3.1 🔴 Password reset does not terminate other sessions

**What happens.** `PasswordResetConfirmView` (`auth_views.py:518-554`) sets the
new password, clears the reset token, saves. Nothing else. No token blacklisting,
no invalidation.

**Why it's worse than a 24-hour window.** The attacker's refresh token also
survives. `ROTATE_REFRESH_TOKENS=True` mints a *fresh* 7-day token on every
refresh — so an attacker who keeps using the session simply never loses it. The
victim changes their password, sees a success message, and the attacker is still
inside. There is no "active sessions" screen for them to notice, either.

**The fix — one line:**

```python
SIMPLE_JWT = {
    ...
    "CHECK_REVOKE_TOKEN": True,   # default False
}
```

Verified in the installed version (`settings.py:45-47`, `tokens.py:213`,
`authentication.py`): with this on, `for_user` stamps an md5 of the user's
password hash into the token as a `hash_password` claim, and `get_user` rejects
any token whose claim doesn't match the current password. The claim is **copied
from refresh → access** (`tokens.py`, `access_token` property), so a stale
refresh token can only mint stale access tokens that fail on first use.

Four things to know before flipping it:

- **It logs everyone out at deploy.** Existing tokens carry no claim, so they all
  fail the comparison. Acceptable, but announce it — don't ship it at 09:00 on a
  Monday.
- **OAuth users are safe.** `set_unusable_password()` is called only in the
  signup branch (`oauth_views.py:329`), never on subsequent logins, so their
  password field is stable and the claim is stable with it.
- **It's a change-detector, not a security primitive.** md5 over an already-slow
  password hash is fine for this purpose; it never sees the plaintext.
- **It only covers password *changes*.** It does **not** cover logout, "sign out
  everywhere", or admin-initiated revocation — see §3.2, which PR 1 shrinks but
  does not close. For those, add a `sessions_valid_from` timestamp on
  `CustomUser` and compare it to the token's `iat` in a `JWTAuthentication`
  subclass — free, for the reason in §2.3. I'd defer that until 2FA lands, since
  "sign out everywhere" belongs on the same security-settings screen.

**One thing PR 1 must ship with, or it degrades UX instead of improving it.**
`CookieTokenRefreshView` (`auth_views.py:347`) validates only the refresh token's
signature and expiry — `TokenRefreshSerializer` never calls `get_user`, so it
doesn't see the hash claim. A revoked session therefore gets **200 with a fresh
access token**, and that token then 401s on every real call. Correct as security;
bad as behaviour, because of how the frontend is wired:

- `AuthContext.forceSignOut` fires only when the **refresh endpoint** returns
  401/403 (`AuthContext.tsx:160`).
- The global axios interceptor **deliberately skips 401** — "that's the
  auth-refresh path (AuthContext retries / signs out)" (`services/api.ts:55`).

So neither path triggers. A user who changes their password on device A leaves
device B in a silent zombie state: refresh succeeds, every request 401s, no
toast, no redirect, app looks broken.

**Fix in PR 1, API-side:** have `CookieTokenRefreshView` compare the refresh
token's hash claim to the user's current password hash and return **401** on
mismatch. That keeps the existing frontend contract ("refresh 401 ⇒ sign out")
intact and needs no frontend change. Doing it frontend-side instead would mean
teaching the interceptor to distinguish "expired, retry" from "revoked, sign
out", which is the harder version of the same fix.

**Do NOT shorten `ACCESS_TOKEN_LIFETIME` yet.** An earlier draft of this doc
recommended 30–60 min in the same PR. That is unsafe as the frontend stands, and
the reason is a pre-existing bug worth knowing about on its own:

**There is no proactive token refresh.** `AuthContext` refreshes only when
`accessToken` is `null` (`AuthContext.tsx:273-279`), and *nothing sets it to
null on expiry* — no `exp` watcher, no timer, and the axios interceptor
deliberately skips 401 because it assumes AuthContext owns that path
(`services/api.ts:55`). The only `setAccessToken(null)` outside initial state is
in `forceSignOut`.

So an expired access token silently breaks the session until the user reloads
the page. At 24h almost everyone reloads first, which is why nobody has reported
it. At 30 minutes it would happen to every user, twice an hour.

**This is a live (if mild) bug today** — a tab left open past 24h is already
dead in exactly this way. Fixing it is the prerequisite for shortening the
lifetime, and the minimal version is a 401 branch that sets `accessToken` null,
which routes into the existing refresh → 401 → `forceSignOut` path. Frontend
work, so it's out of scope for a security-only PR.

### 3.2 🟡 Logout leaves a working access token

Same root cause, milder: logout blacklists the refresh token but the access token
keeps working for up to 24h. On a shared machine, "sign out" doesn't fully sign
out.

**`CHECK_REVOKE_TOKEN` does not help here** — logout doesn't change the password,
so the hash claim still matches. PR 1 only shrinks this window (24h → 30-60 min)
by shortening the token lifetime. **Only `sessions_valid_from` closes it**: bump
the timestamp on logout, reject any token whose `iat` predates it. Free per §2.3,
and it's the same field that buys "sign out everywhere" and admin revocation —
which is why it belongs with the 2FA settings screen rather than in PR 1.

### 3.3 🟡 genos-collab can mint tokens, not just verify them

`genos-collab/server.js:88` verifies with:

```js
jwt.verify(token, JWT_SECRET, { algorithms: ["HS256"] });
```

`JWT_SECRET` is the same value as genos-api's `SIGNING_KEY`. HS256 is symmetric —
**the key that verifies is the key that signs**. A compromise of the collab
service (a Node process with a much smaller attack surface, but also much less
scrutiny) yields the ability to forge a token for any user against the main API.

genos-sockets is **not** affected: no handler decodes anything — it forwards
the JWT to genos-api and lets the API decide. Since MIP-621 it doesn't hold
the key at all (the unused `flask_jwt_extended` init is gone). The api → collab
body push is signed with its own `COLLAB_INTERNAL_SECRET` (MIP-621), so the
user-token key is no longer what lets the api into collab. Collab's copy of
it still verifies user tokens, and still mints them, which is what the fix
below removes.

**The fix:** asymmetric signing. genos-api signs with an RS256/ES256 private key;
collab holds only the public key and can verify but never mint.

```python
"ALGORITHM": "RS256",
"SIGNING_KEY": os.environ["JWT_PRIVATE_KEY"],
"VERIFYING_KEY": os.environ["JWT_PUBLIC_KEY"],
```

This is a coordinated change across api + collab + Terraform + `docker/.env`, not
a one-liner. Migrate with a dual-accept window: collab verifies RS256 *or* the
old HS256 secret for one deploy cycle, then drop HS256. Getting the order wrong
disconnects every open note editor.

**Built (MIP-2243), inert until a switch is set.** The api's backend
(`origin/services/jwt_backend.py`) and collab's verifier (`tokenVerify.js`) both
choose the key from the token's `alg` header and then allow only that algorithm:
HS256 with the shared secret while `JWT_ACCEPT_HS256` is on, RS256 with
`JWT_PUBLIC_KEY`. `none`, HS512 and a public key used as an HMAC secret are
refused. Signing stays HS256 until `JWT_SIGNING_ALGORITHM=RS256`.

**Do it with `rotate run JWT`** ([`SECRET_ROTATION.md`](SECRET_ROTATION.md), MIP-2687), which differs from
the steps below in two ways (2026-11-29): the 7-day window (step 5) is **skipped**, because a leaked
`JWT_SECRET_KEY` forges sessions while HS256 is accepted, so everyone signs in again once; and
`JWT_PRIVATE_KEY` goes on **backend-django only**, because no cron mints a token. Later key rotations
sign nobody out: `JWT_EXTRA_PUBLIC_KEYS` (api and collab) holds more public keys that only verify.

The rollout as first planned (every step is reversible until step 6; steps 1-3 sign nobody out):

1. Merge and deploy the api and collab PRs with no new variables. Nothing changes.
2. Generate the key pair off-box (`openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:3072`,
   then `openssl pkey -pubout`); store the private key only in a password manager and on
   backend-django.
3. Set `JWT_PUBLIC_KEY` on **backend-collab first**, then on backend-django (verifiers
   before the signer; the api still signs HS256). Redeploy both. Nothing changes.
4. Set `JWT_PRIVATE_KEY` and `JWT_SIGNING_ALGORITHM=RS256` on backend-django and every cron.
   New tokens are RS256; old HS256 tokens keep working. Nobody is signed out. Rollback: set
   the algorithm back to `HS256`.
5. Window: wait one refresh lifetime (7 days) so every client has swapped to RS256.
6. Cutover, together with MIP-791 Tier C: set `JWT_ACCEPT_HS256=false` on backend-django,
   the crons and collab, then **delete `JWT_SECRET_KEY` and `JWT_SECRET`** from collab and
   rotate `JWT_SECRET_KEY` on the api (it is then only the `JWT_SECRET_KEY` the boot check
   still wants: give it a fresh random value). Everyone still on an HS256 token is signed
   out once; a token forged with the old secret is refused from this step on.

### 3.4 🔴 Password reset can give an OAuth-only account a real password

Found while implementing §3.1. Neither `PasswordResetRequestView` nor
`PasswordResetConfirmView` looks at `primary_auth_provider` — the request view
filters on `email__iexact` and `is_deleted` only, and confirm filters on the
token hash and expiry. So a reset run against a Google- or GitHub-signup account
calls `set_password()` on it and gives it a working email/password login.

Nothing downstream blocks that login: OAuth signups are created with
`is_email_verified=True`, so the verification gate in `CustomTokenObtainPairView`
passes, and `check_password` now succeeds because the password is real. Before
the reset it failed, because `set_unusable_password()` stores a `!`-prefixed hash
that can never match.

**It is not a takeover on its own.** Anyone can request a reset for a known
address, but the mail lands in the *owner's* inbox. What it does is expand the
attack surface badly: it converts "read the victim's email once" into a
permanent password login that **bypasses everything the provider was doing for
us** — Google's own MFA, its anomaly detection, and an organisation's ability to
disable the account centrally. The victim's Google account stays secure and
their Genos account is still compromised.

This is the same class of bug as the one fixed in api #205 with
`_can_sign_in_with`: *the existence of an identity never implies it may be used
to sign in.* That fix covered connected Google accounts; this is the password
side of the same rule.

**Fix:** refuse the reset unless `primary_auth_provider == "email"`, on **both**
endpoints — the request side to stop minting tokens, and the confirm side
because tokens minted before the gate existed stay live for their TTL. The
request side must still return 200 and stay silent so it remains
enumeration-safe, and confirm must return the same 400 as an unknown token so it
adds no signal.

Worth a follow-up: a Google user who clicks "forgot password" now receives
nothing at all. Emailing them "you signed up with Google, sign in with Google"
is better UX and leaks nothing, because that mail only ever reaches the real
owner.

---

## 4. 2FA (TOTP)

### 4.1 Why TOTP and not passkeys

Passkeys/WebAuthn are strictly better security — phishing-resistant, no shared
secret, no code to retype. But TOTP is what buyers and security questionnaires
mean by "2FA", it works on any authenticator app with no device-registration UX,
and it's perhaps a third of the work. **Ship TOTP now, passkeys later as a UX
upgrade.** They coexist fine. (Passkeys have since been built: §4.8.)

Library: **`pyotp`** — small, dependency-free, no Django coupling. Not
`django-otp`, which is built around Django's session auth and fights a JWT API.

### 4.2 The one thing that must be right

**The second factor must be enforced before the token pair is minted.**

The wrong shape — mint access + refresh on correct password, then show a 2FA
screen in the UI — is a client-side check. Anyone who calls the API directly with
`curl` skips it entirely, and the 2FA is decorative.

The correct flow:

1. `POST /signin/` with credentials → if the user has TOTP enabled, return a
   short-lived (~5 min) **MFA-pending token** and **no** access/refresh pair, and
   **no** refresh cookie.
2. `POST /signin/mfa/` with the pending token + the 6-digit code → *now* mint the
   real pair and set the refresh cookie.

Slot the branch exactly where the `is_email_verified` gate already sits
(`auth_views.py:218-241`), before `super().post()`. That gate is already the
right shape; this is the same pattern with a second step.

### 4.3 The trap that silently disables 2FA

**The MFA-pending token must not authenticate anything.**

If it's minted as a plain simplejwt `AccessToken` with a short lifetime, it *is*
a valid bearer token for every endpoint in the API — `DEFAULT_AUTHENTICATION_CLASSES`
accepts it, `IsAuthenticated` passes, and an attacker who knows the password
reads and writes everything without ever entering a code. 2FA would be bypassed
completely while appearing to work in the browser.

Use a distinct token class with a `purpose: "mfa_pending"` claim, and have the
authentication class **reject any token carrying that claim**. Write the test as
"pending token against a normal endpoint → 401", not "pending token verifies at
the MFA endpoint" — the second passes against the broken version.

### 4.4 The rest of the checklist

- **Recovery codes.** 8–10 single-use codes, hashed at rest, shown **once** at
  enrolment. Without them, a lost phone is a support ticket that ends in manual
  DB surgery. Consuming one should be marked used atomically.
- **Throttle the verify endpoint, per user.** Six digits is 1,000,000
  combinations, but a 30-second window with ±1 step drift means ~3 codes are
  valid at any moment — that's ~1 in 333,000 per guess, which is *not* safe
  against an unbounded attacker. Per-IP throttling is not enough (rotate IPs);
  lock the *account* after ~5 failures. This is the most commonly botched part of
  a TOTP build.
- **Reject replay.** Store the last consumed timestep; a code already used inside
  its window must not work twice.
- **Require the current password** to enrol *and* to disable. Disabling 2FA from
  a hijacked live session is otherwise trivial.
- **Encrypt the TOTP secret at rest** with Fernet — we already do exactly this
  for OAuth tokens in `ConnectedAccount`, so reuse that helper.
- **Rate-limit enrolment confirmations** too, and never return the secret again
  after enrolment completes.

### 4.5 Where it touches

| Repo | Change |
| --- | --- |
| genos-api | `UserMFA` model (or fields on `CustomUser`), enrol/confirm/verify/disable/regenerate endpoints, MFA branch in `CustomTokenObtainPairView`, pending-token class + auth-class rejection |
| genos-frontend | Enrolment flow with QR + recovery-code download in Settings → Security; second step in the sign-in flow |
| genos-docs | Runbook: what support does when a user loses both phone and recovery codes |

That last row is not filler. Decide the account-recovery policy **before**
launch, because the answer ("prove identity how?") is a policy question, and the
absence of an answer becomes a social-engineering hole.

### 4.6 Open decision — OAuth logins

If a user signs in with Google, Google has already applied its own MFA. Enforcing
our TOTP on top is redundant for most, and reduces sign-in completion. The common
industry choice is to enforce app-level TOTP on **password** login only. But some
enterprise checklists want "MFA on all authentication paths" regardless.

My recommendation: **password logins only**, with the model built so we can flip
it per-team later if a buyer demands it.

### 4.7 Open decision — enforcement

User-opt-in is straightforward. Team-enforced ("this team requires 2FA") needs:
a team-level setting, a grace period with nagging, a blocking interstitial after
it expires, an admin exemption path, and a rule for what happens to team members
who are also in other teams. Roughly double the work.

**Never flip enforcement globally on a live app** — it locks out every user who
hasn't enrolled, including the ones who can't reach support.

### 4.8 Passkeys (on in production)

**On in production since 2026-12-07, 21:05 JST** (Ken's decision, MIP-2985). The
switch is `PASSKEYS_ENABLED`, off by default in the code. Ken's real-device check
passed the same evening (MIP-2984); a real-browser test with a virtual
authenticator is in genos-frontend. Written from the code on `main`
(`origin/services/passkeys.py`, `passkey_register.py`, `passkey_auth.py`,
`passkey_alert.py`, `recent_auth.py`, the passkey views).

**What it is.** A WebAuthn credential kept by the person's device or password
manager. The server stores the public key, never a secret. Registration and every
use require **user verification** (face, fingerprint or device PIN), so a passkey
counts as two factors and a passkey sign-in asks for no 6-digit code. No device
attestation is requested.

**Relying party: derived, not configured.** The RP ID is the hostname of
`FRONTEND_BASE_URL` and the only accepted origin is that URL's scheme, host and
port (`genosai.dev` in production). **Never change that host once people have
passkeys: every passkey stops working.**

**Where a passkey is accepted**

| Gate | Rule |
| --- | --- |
| Sign-in | Button or browser autofill. No email is asked and no account is looked up; every failure gets one answer. Refused for an inactive account, an unverified email-and-password account and a paused passkey. Throttled per IP, no human check (CAPTCHA) |
| Second step | Only after the right password, when two-step verification is on and the person has a usable passkey. A failed passkey counts toward the same lock as a wrong code. Passkeys alone do not turn two-step verification on |
| "Confirm it's you" | Same short-lived token (10 minutes) as the password: API keys, webhooks, AI-app connections, re-enabling a paused API key or AI app, and adding or removing a passkey. **Not** re-enabling a paused passkey (password only) |

The session is the same pair, cookie and family as a password sign-in, so sign-out,
refresh-reuse revocation and "a password reset ends every session" apply unchanged.

**Adding and removing.** Both ask "Confirm it's you". A person can hold **20**
passkeys. Challenges are single-use, tied to one purpose and (where known) one
person, live 5 minutes, and are refused if the cache is down.

**Accounts with no password** (Google or GitHub only). With nothing to type, they
confirm with an existing passkey, or with a provider sign-in **less than 5 minutes
old** (the way to add the first one). The provider step is its account picker, a
click, not a re-entered password (Ken accepted that, 2026-12-07). With the switch
on, the same rule also applies to API keys, webhooks and AI-app connections,
which these accounts were not asked about before.

**Synced and device-bound.** Both are accepted. A synced passkey (iCloud
Keychain, Google Password Manager, a password manager) shows **Synced** in
Settings; a device-bound one (a security key, for example) does not.

**Pause states.** A paused passkey cannot sign in, be the second step or confirm.

| Why | When | How it comes back |
| --- | --- | --- |
| Signature counter did not go up (a possible copy; synced passkeys report 0 and are not compared) | The use is **always** refused. The passkey is paused only with `CREDENTIAL_AUTOSUSPEND_MODE=enforce` (production since 2026-12-06, [`ALERTS.md`](ALERTS.md)) | It does not. The owner removes it and adds it again |
| Reset review: added in the **7 days** before a password reset | At the moment the reset completes. Older passkeys are untouched | The owner chooses **Confirm** on its row and types the **new password** (another passkey is not enough), or removes it |

**A password reset does not remove passkeys** (Ken, 2026-12-07: a reset proves
only the mailbox, and a mailbox taker must not be able to erase them). The reset
email says how many the account has. A second reset within 7 days of adding a
passkey pauses it again, even if it was confirmed.

**Owner emails** (security notices, no opt-out): added and removed (the app's 7
languages); paused (English and Japanese, others read English; passkeys paused
together arrive as one email). None goes to an account with no real address.

**The two-step lock.** A failed passkey at the second step counts like a wrong
code. A passkey **sign-in** (no password) does not look at that lock, so a person
locked out by wrong codes can still sign in with a passkey.

**Audit.** `passkey.added`, `.removed`, `.renamed`, `.suspended`, `.resumed`,
`.reauth`. A passkey sign-in is `signin.succeeded` / `signin.failed` with
`method: passkey`. A passkey used as the second step succeeds as
`signin.succeeded` with `second_factor: passkey`; it fails as `signin.failed`
(`stage: second_step`) plus `mfa.failed` (`stage: signin_passkey`). A failed
"Confirm it's you" is `recent_auth.failed` (repeated failures alert and email the
owner). No credential id, key or name in the metadata.

**Removal paths.** The person, in Settings → Security; account deletion;
`operator_mfa_reset --passkeys` ([`MFA_LOST_DEVICE_RUNBOOK.md`](MFA_LOST_DEVICE_RUNBOOK.md)).
Removing a passkey does **not** end sessions already open.

**The switch.** `PASSKEYS_ENABLED=true` is set on `backend-django`. **Undo: set
`PASSKEYS_ENABLED=false`** (one redeploy). Off, every passkey route answers 404, the frontend hides all passkey UI,
and nothing else changes. Saved passkeys stay in the database and work again if
it is turned back on. While off, people who relied on a passkey use their
password (plus code) or Google/GitHub.

---

## 5. Okta and enterprise SSO

### 5.1 Two different products share the name

This is the part most worth being precise about, because "should we use Okta" is
really two unrelated questions:

**(a) Okta as *our* identity provider** (Okta Customer Identity, formerly Auth0).
We'd outsource our entire login system — email/password, Google, GitHub — to
Okta and hold only a user id.

**Recommendation: no.** It would throw away `ConnectedAccount`,
`is_login_identity`, `primary_auth_provider`, and the multi-account Google model
we just shipped in api #205 — which exists because Google accounts serve two
roles here (login identity *and* calendar API connection). A hosted IdP models
the first and not the second. We'd pay per-MAU to lose a feature.

**(b) Enterprise SSO** — a *customer's* Okta federates into our app, so their
employees sign in with their corporate identity and their IT team controls
access centrally.

**This is what "we support Okta" means in B2B SaaS, and it does not involve
buying Okta at all.** We implement SAML 2.0 and/or OIDC as a *Service Provider*.
Okta is then just one IdP among Azure AD / Entra, Google Workspace, OneLogin,
Ping — and the same implementation serves all of them. A customer configures us
from their side.

### 5.2 What actually blocks (b)

Not an auth library. A **data model**.

`TeamMaster` (`origin/models/common/team_models.py:17`) has `team_name`,
`team_email`, `owner`, `plan`, `stripe_customer_id`. There is **no verified
domain field and no organization concept above teams**. Every part of enterprise
SSO hangs off a container we don't have:

- **Which IdP config applies to this login?** Resolved by email domain →
  organization. We can't resolve it.
- **Domain verification.** Claiming `@acme.com` must require a DNS TXT record.
  Otherwise anyone registers `acme.com` and intercepts Acme's employees.
- **JIT provisioning.** First SSO login creates the user and puts them in the
  right org with the right role.
- **SCIM deprovisioning.** When IT offboards someone in Okta, their access here
  must die. For most enterprise buyers this is the *actual* requirement — SSO
  without deprovisioning fails the security review.

So the prerequisite is: **model an Organization with verified domains, and decide
how it relates to the existing team model.** That's a substantial piece of work
with implications well beyond auth (billing, admin, ACLs), and it should be
designed on its own merits, not as an SSO side-effect.

### 5.3 Build vs. buy, when we get there

- **Build** (`pysaml2` / `python3-saml`): no per-connection cost, full control.
  SAML's edge cases are genuinely endless — certificate rotation, signed vs.
  encrypted assertions, IdP-initiated flows, per-vendor quirks. For a team this
  size that's a real ongoing tax.
- **Buy** (WorkOS, Stytch, Descope, Auth0 Enterprise Connections): one API,
  they absorb the per-IdP quirks and usually ship SCIM alongside. Priced per
  connection per month, which lands naturally on an enterprise-tier price.

**Lean buy**, at least for the first customers — the first enterprise deal will
have a deadline, and SAML debugging against someone else's Okta tenant is not
where you want that deadline spent. I have **not** verified current pricing;
check before committing.

### 5.4 When

**When a named prospect asks and the deal justifies it.** Enterprise SSO is a
sales-unblocking feature, not a security improvement for existing users — every
current user is better served by items 1–3. Building it speculatively means
building an org model to a guess about what buyers want.

If you want to be *ready* without building it: make sure the answer in a sales
conversation is "yes, on the enterprise tier, with a short lead time" — that's
usually enough to keep a deal alive.

---

## 6. Build order

| PR | Repo | Content | Depends on |
| --- | --- | --- | --- |
| 1 | api | ✅ **SHIPPED (api #207).** `CHECK_REVOKE_TOKEN=True`; 401 from `CookieTokenRefreshView` on a stale hash claim (§3.1); password reset refused for OAuth accounts on both endpoints (§3.4); 21 tests. `ACCESS_TOKEN_LIFETIME` deliberately left at 24h — see §3.1 | — |
| 2 | api | `UserMFA` model + enrol/confirm/disable endpoints, Fernet-encrypted secret, hashed recovery codes | 1 |
| 3 | api | MFA branch in sign-in; pending-token class; auth-class rejection of pending tokens; per-user verify throttle + replay guard | 2 |
| 4 | fe | Settings → Security: enrol with QR, recovery-code download, disable-with-password | 2 |
| 5 | fe | Two-step sign-in | 3 |
| 6 | docs | Support runbook for lost-device recovery | 3 |
| 7 | api + collab + platform | RS256 with a dual-accept window in collab, then drop HS256 | independent |
| 8 | — | Org + verified domains → SSO | deferred, see §5.4 |

PR 1 is independent of everything else and should not wait for the 2FA design.

### Two rollout constraints

- **PR 1 ends every existing session on deploy** — tokens minted before the flag
  carry no claim, so they fail. But be precise about what users *see*: because
  the interceptor skips 401 and nothing nulls `accessToken` (see §3.1), an open
  tab **zombies** rather than signing out — refresh keeps succeeding, everything
  else fails — until the user reloads, at which point the new refresh-view 401
  gives them a clean redirect to sign-in. Most people reload within minutes, so
  this is acceptable; "everyone gets signed out" would be the wrong thing to
  tell support.
- **PR 7 is a coordinated multi-service deploy.** Wrong order disconnects every
  open note editor. The dual-accept window exists precisely so the two deploys
  don't have to be simultaneous.

---

## 7. What this plan deliberately leaves out

- **Account lockout on failed passwords.** The existing burst + sustained
  throttles cover credential stuffing, and per-account lockout without care is a
  denial-of-service vector against known email addresses.
- **Audit log of auth events.** Worth having (and enterprise buyers ask), but it
  belongs with the org model in §5, not before it.
- **Active-session management UI.** Depends on `sessions_valid_from` (§3.1);
  natural to add alongside the 2FA settings screen, not before.
- **Rotating `JWT_SECRET_KEY` on a schedule.** Moot once §3.3 moves us to a
  keypair; revisit as key rotation then.
