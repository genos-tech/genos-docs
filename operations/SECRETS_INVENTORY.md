# Secrets inventory

Every credential production depends on: its name, where it lives, who owns
it, and what a rotation breaks. **Names only. Never put a value in this file,
in a PR, or in a task comment.**

Production runs only on Railway (see [`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md)).
GCP isn't used; the `GCP_*` docs and `genos-platform/infra/gcp` describe a
deployment that doesn't exist.

Keep the **Last rotated** column current. "Unknown" means nobody recorded it,
so treat that secret as never rotated.

## Shared between services

A rotation here has to land on every service in the row at once. A mismatch
fails auth between services, not at boot.

| Name | Services | Protects | Owner | Last rotated | A rotation breaks |
| --- | --- | --- | --- | --- | --- |
| `JWT_SECRET_KEY` (collab: `JWT_SECRET`) | backend-django, every genos-api cron, backend-flask, backend-collab | Signs every access and refresh token, the collab push token, and the socket and collab handshakes | Ken | Unknown | Every session: everyone is signed out. Redeploy all four together. |
| `DATABASE_URL` (collab: `PG_PASSWORD`) | backend-django, every cron, backend-collab | Postgres. The URL is Railway's reference variable | Railway | Unknown | Nothing, if every service reads it as a reference variable rather than a pasted copy |
| `REDIS_URL` | backend-django, crons that rate-limit or lock | Redis | Railway | Unknown | As `DATABASE_URL` |

## genos-api (backend-django and its crons)

| Name | Protects | Owner | Last rotated | A rotation breaks |
| --- | --- | --- | --- | --- |
| `DJANGO_SECRET_KEY` | Django signing: OAuth `state`, email unsubscribe links | Ken | Unknown | In-flight OAuth logins and every unsubscribe link already sent. Reset, invite and verification tokens are stored as hashes, so they survive. |
| `OAUTH_TOKEN_ENCRYPTION_KEY` | Fernet key: stored OAuth tokens and outbound webhook signing secrets | Ken | Unknown | **Everything already encrypted.** `origin/services/crypto.py` holds one key (no `MultiFernet`), so a new key can't decrypt any of it and there's no re-encryption path yet. Don't rotate it until one exists. |
| `OPENAI_API_KEY` | Embeddings and LLM calls | Ken | Unknown | Nothing, if the old key is revoked after the deploy |
| `GEMINI_API_KEY` | Gemini through AI Studio (RAILWAY_DEPLOY §4.6.3, option A) | Ken | Unknown | As above |
| `GEMINI_SA_BASE64` | The Vertex service-account JSON (option B), decoded to `GEMINI_SERVICE_ACCOUNT_FILE` at boot. It's a long-lived private key: rotate it by creating a new key on the service account, then deleting the old one | Ken | Unknown | Nothing, if the old key is deleted after the deploy |
| `CLAUDE_API_KEY` | Optional alternate LLM provider | Ken | Unknown | As above |
| `COHERE_API_KEY` | Reranking | Ken | Unknown | As above |
| `TAVILY_API_KEY` | Agent web search | Ken | Unknown | As above |
| `GIPHY_API_KEY` | GIF picker | Ken | Unknown | As above |
| `RESEND_API_KEY` | Outbound email | Ken | Unknown | As above |
| `ANYMAIL_RESEND_SIGNING_SECRET` | Verifies Resend's bounce/complaint webhooks | Ken | Unknown | Webhooks until the Resend endpoint and the variable match again |
| `STRIPE_SECRET_KEY` | Billing API | Ken | Unknown | Nothing, if rolled in the Stripe dashboard with an overlap |
| `STRIPE_WEBHOOK_SECRET` | Verifies Stripe webhooks | Ken | Unknown | Webhooks until the endpoint's secret and the variable match again |
| `GITHUB_OAUTH_CLIENT_ID` / `GITHUB_OAUTH_CLIENT_SECRET` | "Connect GitHub" | Ken | Unknown | In-flight connects. Stored tokens keep working. |
| `GITHUB_WEBHOOK_SECRET` | Verifies GitHub PR webhooks. One secret for every installation | Ken | Unknown | Every webhook until each repo's hook uses the new secret |
| `GOOGLE_OAUTH_CLIENT_ID` / `GOOGLE_OAUTH_CLIENT_SECRET` | Google sign-in and calendar connect | Ken | Unknown | In-flight sign-ins |
| `WEBPUSH_VAPID_PRIVATE_KEY` / `WEBPUSH_VAPID_PUBLIC_KEY` | Web Push. The frontend's `VITE_VAPID_PUBLIC_KEY` must be the same pair | Ken | Unknown | **Every push subscription.** Browsers must resubscribe, and the frontend has to be rebuilt with the new public key. |

## genos-sockets (backend-flask)

| Name | Protects | Owner | Last rotated | A rotation breaks |
| --- | --- | --- | --- | --- |
| `FLASK_SECRET_KEY` | Flask session signing | Ken | Unknown | Nothing that persists |
| `JWT_SECRET_KEY` | See "Shared" | | | |

## genos-collab (backend-collab)

`JWT_SECRET` and `PG_PASSWORD`: see "Shared".

## genos-frontend (built into the bundle)

`VITE_*` values are compiled into JavaScript that every visitor downloads.
They are public by construction, so a secret must never be given a `VITE_`
name.

| Name | Notes |
| --- | --- |
| `VITE_POSTHOG_KEY` | PostHog project key. Public by design: it can only send events. |
| `VITE_VAPID_PUBLIC_KEY` | Public half of the VAPID pair above |

## Outside Railway

| What | Where | Owner | Notes |
| --- | --- | --- | --- |
| OpenSearch | No credentials yet: the security plugin is off, and only the private network reaches it | — | MIP-721 adds a user and TLS. They'll belong in the genos-api table. |
| Genos API keys (`gnos_…`) | Created per user in Settings and stored as SHA-256 hashes | Each key's owner | Revoke unused ones in Settings. A key used by an agent is stored on that machine; keep it in the OS keychain, not in a script. |
| WarpStream account and agent keys (`aks_…`) | WarpStream console | Ken | Used only by the 2025 experiments in `genos-platform/infra/deployments`. Three keys were committed there, so revoke them. |
| GitHub `genos-tech` org | GitHub | Ken | Secret scanning: each repo runs the blocking `secret-scan` workflow (gitleaks). On genos-frontend, which is public, also turn on GitHub secret scanning and push protection. |

## When a secret leaks

1. **Revoke it at the issuer first** (the provider console, or a new random
   value on Railway). Deleting it from a file or rewriting git history doesn't
   unpublish it: forks, clones, CI logs and caches already have it.
2. Set the new value on every service in its row, then redeploy them together.
3. Update **Last rotated** here.
4. If it was committed, add its gitleaks fingerprint to that repo's
   `.gitleaksignore` only **after** step 1, with a comment saying it was revoked.
