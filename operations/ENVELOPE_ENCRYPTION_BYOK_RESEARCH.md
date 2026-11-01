# Per-tenant envelope encryption and BYOK: research (MIP-623)

**Status:** research only, 2026-11-01. Nothing here is built or scheduled.
Read against code in `genos-api` and `genos-collab` at `main` on that date.
Anything I could not confirm from code or an existing doc is marked
**unverified**. No prices or vendor features are quoted from memory as fact.

## 1. Recommendation (read this, skip the rest if short on time)

**Do not build per-tenant keys or BYOK now.** The owner's milestone comment
(MIP-617, 2026-08-09) already says to do table-stakes encryption first and defer
BYOK until a customer asks. The code supports that call: per-tenant keys
would not stop the leaks MIP-617 is worried about (§2), and the content they
exist to protect is not encrypted at all today, so "per-tenant" would really
mean "encrypt all customer content for the first time" (§3).

**Build when** one of these happens (§8): a signed or late-stage customer makes
BYOK or customer-revocable keys a written condition; a compliance regime or
security questionnaire we want to pass requires per-customer keys or
cryptographic erasure; or we need tenant-level erasure that retention and
soft-delete cannot give.

**Cheap preparation now** (§8): keep content out of new plaintext stores,
make the next change to `crypto.py` a versioned, self-describing format, and
fix the nullable tenant links on tasks and notes. None of it needs a KMS.

## 2. What per-tenant keys solve here, and what they do not

They would give: a leak of one tenant's DEK exposes one tenant; deleting a
tenant's wrapped DEK makes that tenant's *encrypted* rows unreadable
(crypto-shredding); and rotating the master key rewraps N small DEK rows rather
than rewriting every encrypted row, which is what `rotate_field_keys` does
today (`origin/management/commands/rotate_field_keys.py`). That last one is the
one benefit available even with a single tenant.

They would **not** help against any of the following, which is most of the
realistic threat list:

| Threat | Still exposed under per-tenant keys? | Why |
| --- | --- | --- |
| Compromised app server (RCE, a bug in an endpoint) | **Yes** | The app holds the key material and decrypts for every tenant it serves. |
| Search index | **Yes** | OpenSearch needs plaintext (`search_text`, snippets, BM25 and ICU/kuromoji analyzers, `origin/search_engine/index_config.py`). One shared index, one `genos_app` login (SECRETS_INVENTORY). |
| LLM providers and MCP clients | **Yes** | Agent and Spotlight send decrypted content to OpenAI, Gemini or Claude; embeddings are derived from content and sent to the embedding provider. Revoking a key cannot recall what was sent. |
| Logs | Partly | Redaction exists (`apis/log_redaction.py`, `genos-collab/logRedaction.js`) but it is pattern-based, not a key control. |
| Redis | **Yes** | `origin/services/task_cache.py` stores the serialized project task list (up to ~1 MB of JSON) for 5 minutes. |
| Backups and restores | **Yes, and worse** | A restored dump brings shredded data back if the KEK is escrowed (§7). |
| Someone with the Railway account | **Yes** | Today's keyrings sit in Railway variables on every genos-api service (RAILWAY_DEPLOY §3.2). A KEK in env is the same trust domain as the database. |
| Customer's own admins and exports | **Yes** | Not a crypto problem. |

What it does buy: smaller blast radius for a **database-only** leak (dump,
replica, backup, SQL injection that reads tables but not env), cleaner
tenant erasure on the encrypted columns, and a sales answer for customers who
ask. That is a real but narrow set.

## 3. Where the data is (verified in code)

**Encrypted today** (Fernet keyring `FIELD_ENCRYPTION_KEYS`, `origin/services/crypto.py`):

| Column | Model | Owning tenant |
| --- | --- | --- |
| `email`, `phone_number`, `base_country`, `current_location`, `about_me` | `CustomUser` (`user_models.py`) | **None.** A user belongs to many teams via `TeamMembers`. |
| `provider_email`, OAuth access/refresh tokens | `ConnectedAccount` | The user |
| `p256dh`, `auth` | `PushSubscription` | The user |
| `address` | `EmailSuppression` (`notification_models.py`) | Global |
| `invited_email` | `TeamInvite` | Team |
| `team_email` | `TeamMaster` | Team |
| webhook `secret_encrypted` | `WebhookEndpoint` | Team |

Email lookups use HMAC-SHA256 blind indexes under a separate ring
`BLIND_INDEX_KEYS` (`origin/services/blind_index.py`): `USER_EMAIL`,
`TEAM_EMAIL`, `INVITE_EMAIL`, `SUPPRESSED_ADDRESS`.

**Plaintext today** (this is what MIP-623's "customer content" means):

| Surface | Where | Tenant link |
| --- | --- | --- |
| Chat messages: `Message.body` (JSON), `body_text`, `metadata` | Postgres, `unified_models.py` | `Channel.team`, non-null `PROTECT`: solid |
| Task bodies `TaskMaster.content`; comments `TaskComments.comment_body` | Postgres, `task_models.py` | `TaskMaster.team` is **nullable, `SET_NULL`**: a gap |
| Note bodies (`PersonalNoteMaster.body`, `TaskNoteMaster.body`, chat notes) | Postgres | `team` is **nullable, `SET_NULL`** on the personal and task notes I read: a gap |
| Collaborative documents `yjs_documents.data` (BYTEA) | Postgres, written by `genos-collab/server.js` | **None in the row.** Key is `document_name` (`task-body:<id>`, `my-note:<id>`, …); the tenant is only knowable by asking Django |
| Attachments, inline images, avatars | Media volume (`MEDIA_ROOT`), plain files; BACKUP_RESTORE §8 | Path prefix, e.g. `chats/<channel>/…` |
| Search chunks and vectors | OpenSearch, one index; `team_id` is a filter field | `RagChunk.team_id` |
| Cached task lists | Redis, 5 min | `(team, project)` key |
| Audit trail | `SecurityEvent` has a nullable `team_id` | Team, for team-level actions only. It records actions; whether reads are audited is **unverified** and I believe they are not |

Two consequences. First, **identity data has no tenant**, so per-tenant keys
cannot apply to the columns that are encrypted now; they would only ever apply
to content. Second, the Postgres leak case for content is already addressed
more cheaply: MIP-773 specifies `age`/`gpg`-encrypted off-Railway dumps (see
the unmerged closeout runbook, PR #137, `operations/MIP-617_CLOSEOUT.md` §6).
Application-level encryption of content with even a single global key adds
little on top of that while OpenSearch stays plaintext.

I grepped for ORM filters that would break if content columns became
ciphertext. Free-text filters on bodies: none found (`body_text=""` in
`retention.py` is an emptiness test; `metadata__comment_id`, `metadata__pr_url`
and `metadata__taskCommentId` in `github_views.py` and `task_views.py` do query
inside `Message.metadata`). Not exhaustive: raw SQL and serializers were not
audited.

## 4. Architecture options

Common vocabulary: DEK = data-encryption key (per tenant, encrypts rows); KEK =
key-encryption key (wraps DEKs); a *wrapped DEK* is stored in a new
`TenantKey` table in Postgres.

| | (a) Status quo + tenant audit | (b) Per-tenant DEK, platform KEK in env | (c) KEK in external KMS / secret manager | (d) BYOK | (e) Client-side E2EE |
| --- | --- | --- | --- | --- | --- |
| **Generate** | n/a | App makes a random 32-byte DEK on tenant creation | Same, KMS wraps it | Customer creates a key in their KMS; Genos gets a grant | Client |
| **Store** | n/a | Wrapped DEK row; KEK ring in `TENANT_KEK_KEYS` env, like today's rings | Wrapped DEK row; KEK never leaves KMS | Wrapped DEK row; KEK stays in the customer's KMS | Client |
| **Rotate** | n/a | New KEK first in ring; rewrap N rows (seconds). DEK rotation = re-encrypt that tenant's rows | KMS-side KEK rotation if the provider offers it (**unverified** per vendor); rewrap | Customer rotates; we rewrap | Not applicable |
| **Revoke** | n/a | Delete wrapped DEK row. Instant for new reads once caches expire | Disable the KMS key. Same cache bound | Customer disables the key. Same cache bound, **plus** our availability now depends on their KMS | Inherent |
| **Protects against** | Nothing new; improves detection | DB-only leak, per-tenant erasure | Above, plus env-only leak (KEK not in env) | Above, plus contractual customer control | Server compromise |
| **Does not protect** | Everything | App server, env, search, LLM, Redis | App server at runtime, search, LLM, Redis | Same, plus anything cached | Search, agent, collab break |
| **Engineering effort** (my estimate, not measured) | Days | ~3–5 weeks: schema `TenantKey`, instance-aware field layer, DEK cache, backfill of every content column, collab change, tests | (b) + 1–2 weeks: KMS client, credentials on every service, outage handling | (c) + 2–4 weeks per KMS family, onboarding flow, key-health monitoring, support runbook | Out of scope |
| **Running cost** | none | none | Provider fees: **unverified, not quoted** | Same, plus customer-support load | n/a |

**(a) Status quo plus tenant-scoped audit.** The cheapest meaningful step.
`SecurityEvent` already carries a `team_id`
(`origin/models/common/security_event_models.py`). Extending it to admin
reads/exports of tenant data answers "who touched our data", which is what most
buyers ask before they ask for keys. Effort is days, no crypto.

**(b) Per-tenant DEK, KEK in env: the minimum envelope.** It shares a trust
domain with the database host (Railway variables), so the KEK protects only
against a database-only leak. Honest framing: it is a blast-radius and
rotation-cost improvement, not new confidentiality against a Railway-level
compromise.

**(c) External KEK.** Options that fit a Railway-only stack, none verified:

| Option | Fit | Caveats |
| --- | --- | --- |
| GCP Cloud KMS | Production may already hold a GCP service-account credential (`GEMINI_SA_BASE64`, SECRETS_INVENTORY, only if the Vertex option is in use), so possibly no new vendor relationship. | Features, regional availability and pricing: **unverified**. It would be a runtime dependency on GCP, while SECRETS_INVENTORY says the GCP deployment is not used. |
| AWS KMS | Widely used. | No AWS account today (RAILWAY_DEPLOY, MIP-617). Cross-cloud credentials. Terms **unverified**. |
| Self-hosted Vault / OpenBao on Railway | No external vendor. | KEK lives with the same provider as the data, which weakens the separation that justifies (c). Unseal-key custody and HA are ours to run. |
| Hosted secret manager (Doppler, Infisical and similar) | Easy to wire to env. | These manage *secrets distribution*, not necessarily wrap/unwrap operations. Whether any offers a wrap API is **unverified**; do not assume. |
| `age`/`sops` | Good for off-Railway backup encryption (already the MIP-773 plan). | **Not a runtime KEK service.** Wrapping a DEK with an `age` recipient whose private key sits in env is option (b) again. |

Every option puts a credential on all 15 genos-api services in RAILWAY_DEPLOY
§3.2 (the web service and 14 crons), plus a startup check like
`validate_web_config` in `apis/settings.py`.

**(d) BYOK.** (c) with the key in the customer's KMS. New failure modes: the
customer disables or deletes their key and Genos loses that tenant's data, which
is the intended outcome and also a support-ticket factory; network and latency to
a KMS we do not run; per-KMS onboarding (cross-account grants differ by
provider); and our alerting must separate "tenant revoked" from "KMS down".
Nothing beyond (c)'s cache and rotation design is shared work, so BYOK is a
sales-gated *increment* on (c), not a separate foundation.

**(e) Client-side E2EE** (out of scope). One paragraph: it is incompatible with
what the product is. Server-side search (OpenSearch, hybrid retrieval), the AI
agent and Spotlight, MCP tools, link previews and notifications, and server
merging in genos-collab (the server applies `replace-blocks` into live Yjs
documents, `genos-collab/bodyReplace.js`) all need the server to read content.
Removing server read access removes those features.

## 5. The hard interactions

| Topic | Finding |
| --- | --- |
| **Email blind index** | Do not make it per-tenant. Sign-in looks the user up by email *before* any tenant is known; a user is in several teams; `TeamInvite` lookups must find a person across teams; `TeamConnection` / `ExternalGrant` (CROSS_TEAM_SHARING) make people appear in other teams' rosters. A per-tenant index key would require trying every tenant's key. Keep `BLIND_INDEX_KEYS` and the identity PII under the platform ring. Per-tenant scope applies to *content only*. |
| **Cross-team sharing** | Access is derived rows (`ChannelMember`, `ProjectMembers` role guest, `NoteFolderPermission`), and nothing re-checks a grant at read time. Content is owned by the host team, so it would use the **host's** DEK and the API would decrypt on behalf of the guest. Shredding the host kills the shared object for guests, which is correct. A guest team's own content is unaffected. |
| **Search (the three options in MIP-623)** | **Per-tenant index:** helps blast radius, purge and shred cleanliness, but does not encrypt the text; many small indices have shard and memory cost (**unverified** for our sizes) and today's single index plus `team_id`/`acl_user_ids` filters would be reworked. **Encrypted snapshot:** protects backup copies only; the live index stays plaintext. **Accept the risk:** the current choice, defended by auth, TLS and no public reach (MIP-721; BACKUP_RESTORE §5). Recommendation: accept, and keep protecting the index as a data store. A shred must still delete that tenant's chunks (see `origin/search_engine/purge.py`; not reviewed for a tenant-wide purge). |
| **AI agent and MCP** | Decrypted content leaves for LLM and embedding providers whatever the key scheme. Per-tenant keys give no protection here; the controls that matter are the MIP-617 redaction/fencing work and provider terms. Say this plainly to customers. |
| **Yjs / collab** | `yjs_documents` is written by Node with no tenant column, and `genos-collab` does **not** hold the field keys (the closeout deletes `FIELD_ENCRYPTION_KEYS` from it). Per-tenant encryption needs either keys in collab or a Django call on every load and store (collab already calls `collab/access/check/` per document, `access.js`, but it returns a role, not a tenant). A binary CRDT blob is encrypted whole, so partial reads are impossible; large documents rewritten on each store pay the full cost. Treat collab as the single biggest implementation risk. |
| **Backups and restores** | MIP-773 escrows both keyrings offline. If wrapped DEKs live in Postgres and the KEK is escrowed, restoring an old dump brings a shredded tenant back. A real shred policy needs a rule such as "a restore replays the tombstone list", plus short backup retention. Also add the KEK to the escrow list, and note a restore drill must now include the unwrap path. |
| **Key rotation cost** | Today: `rotate_field_keys` walks every encrypted row, one `UPDATE … WHERE col = old` each. With envelope: KEK rotation rewraps N rows; only DEK rotation re-encrypts content, and only for one tenant. Fernet tokens carry **no key id** (`crypto.py` docstring), so decrypt tries each key in the ring; a key id in the stored value removes that guesswork. |
| **Crypto-shredding vs deletion/retention** | Today's tools: `account_deletion.py` soft-deletes and anonymizes (about 66 FKs onto `CustomUser`, so a hard delete would be destructive); `retention.py` blanks or deletes by age, off until `RETENTION_*_DAYS` are set; `yjs_documents` is explicitly out of reach of Django's retention. Shredding would be the strong form of *team* deletion (`TeamMaster.is_deleted` soft-delete today), but it **cannot** reach OpenSearch, Redis, the media volume, prior backups or LLM-provider copies, so it is "erased from the primary store" and not a complete erasure claim. Never describe it as instant erasure. |
| **"Instant" revocation** | Not instant. It is bounded by the DEK cache lifetime. That cache replaces today's process-wide `lru_cache(maxsize=1)` in `_get_fernet`; each gunicorn worker on each service keeps its own, keyed by tenant and key id with a TTL. TTL is the revocation latency and the KMS-call budget in one dial. A sensible design TTL is minutes; the number is a decision, not a measurement. |
| **Performance** | Local AES (Fernet) cost per row is small; per-row decrypt across list endpoints (a full task list is up to ~1 MB of JSON, `task_cache.py`) is what to measure, not unwrap calls. Cached DEKs make KMS round-trips one per tenant per TTL per process. Concrete latencies: **unverified, benchmark before committing.** Encrypted content also cannot be filtered or sorted in SQL, so any feature that does so (the `metadata__` filters above) must change. |
| **Where the layer lives** | Django's `get_prep_value` and `from_db_value(value, expression, connection)` never see the model instance, so the existing field classes (`EncryptedTextField`, `EncryptedPIIField`) **cannot** know a tenant. Per-tenant encryption needs instance-aware code (`pre_save` / a descriptor / an explicit helper). Only the hand-encrypted columns (`oauth_views.py`, `services/oauth/tokens.py`, `webhook_models.py`) already have the row in hand. |

## 6. Acceptance criteria map

| MIP-623 criterion | Section |
| --- | --- |
| Envelope design, KMS options from Railway, DEK caching, performance | §4(b)(c), §5 "Revocation", "Performance" |
| Search trade-off (per-tenant index, encrypted snapshot, accept) | §5 "Search" |
| Rotation, revocation, crypto-shred flows | §4 table, §5 "Key rotation", "Crypto-shredding", "Backups" |
| KMS integration points with cost and effort per tier | §4 table (effort), §4(c) (prices unverified) |

## 7. Flows, if built (sketch)

- **Provision:** on `TeamMaster` creation, generate DEK, wrap, insert
  `TenantKey(team_id, kid, wrapped_dek, created_at, status)`.
- **Write:** resolve `team_id` from the row, get DEK from cache (miss: unwrap),
  store `v2:<kid>:<ciphertext>`.
- **Read:** parse `kid` from the value, fetch that DEK; fail closed with a
  distinct error for "tenant revoked" so it is not paged as an outage.
- **Rotate KEK:** add new KEK first, rewrap all `TenantKey` rows, drop old.
- **Rotate DEK:** new `kid`, lazy re-encrypt on write, background sweep.
- **Shred:** mark `status=shredded`, delete the wrapped DEK, purge that tenant's
  OpenSearch chunks and Redis keys, record a tombstone for restore replay, write a
  `SecurityEvent`.

## 8. Triggers, and cheap preparation

**Build per-tenant DEKs (b/c) when any of these is true:**

1. A prospect or customer makes per-customer keys, customer-revocable keys or
   cryptographic erasure a written condition, and the deal justifies roughly a
   month of engineering.
2. A compliance regime or questionnaire we have decided to pass names
   per-tenant keys. (Which regimes, if any: an open question.)
3. We need verifiable tenant-level erasure that soft-delete + retention cannot
   support, and the backup design (§5) can honor it.

**Build BYOK (d) only after (c) exists and** a named customer will pay for it and
accepts the availability trade-off.

**Preparation, ranked by value for the cost. Checked against the code:**

| Step | State today | Action |
| --- | --- | --- |
| Self-describing ciphertext (key id and version in the stored value) | **Not done.** Fernet tokens carry none; `looks_encrypted` detects ciphertext by the `gAAAAA` prefix and length, and three things depend on that: plaintext-tolerant `from_db_value`, the `refuse_ciphertext_lookalike` validator, and `rotate_field_keys`. A prefix like `v2:<kid>:` would break that detection. | At the next change to `crypto.py`, introduce a versioned envelope that reads the old format too, and update `looks_encrypted` in the same change. This is the one step that is cheap now and expensive after content is encrypted. |
| `tenant_id` available at every encrypt/decrypt site | **Not possible for field-based columns**: the field hooks never see the instance. Only the three hand-encrypted sites do. And identity PII has no tenant. | Do not chase this. When content encryption is designed, use an instance-aware layer. Do not retrofit tenancy onto PII. |
| Every content row has a tenant | **Partly.** `Channel.team` is non-null, but `TaskMaster.team` and the personal/task notes' `team` are nullable `SET_NULL`. | Audit for null-team content rows in production and decide the rule (backfill or forbid). Small task. |
| A registry of encrypted columns | **Done** for field-based columns: `encrypted_columns()` in `rotate_field_keys.py` finds them, and `origin/tests/test_field_encryption.py` references the manual-column list. | Keep it; reuse it for any future re-encryption. |
| Tenant-scoped audit | `SecurityEvent` has `team_id`. Read/export auditing unverified. | Option (a): cheap, and the thing buyers ask for first. |
| Don't create new plaintext copies of content | Redis task cache, embeddings and OpenSearch already exist. | Review new features for new content stores. |
| Escrow list includes any future KEK | MIP-773 lists the two rings. | Add the KEK when it exists. |
| Shred-aware backup policy | Not designed. | Decide retention alongside MIP-773/MIP-812. |
| Measure | No decrypt benchmark for large list endpoints. | Benchmark only when a trigger fires. |

## 9. Open questions

1. Is there a named customer, prospect or compliance regime driving this? That
   decides everything above.
2. Should content be encrypted with one global key first, even though it adds
   little beyond MIP-773's encrypted dumps while OpenSearch is plaintext?
3. How many production task and note rows have a null `team`, and what should the
   rule be?
4. Which regimes (if any) do we promise, and do they accept erasure that leaves
   OpenSearch, backups and LLM-provider copies to expire on their own schedule?
5. Backup retention versus shredding: are customers told that erasure completes
   when backups expire?
6. Does Railway state that volumes and Postgres are encrypted at rest? Still a
   dashboard fact (BACKUP_RESTORE §6, MIP-756). It changes what (b) adds.
7. Should `genos-collab` ever hold keys, or call Django per document?
8. Is a KMS dependency acceptable for availability, given Railway-only
   production and a paused GCP deployment?
9. LLM provider terms (retention, training) for customers who ask for keys: the
   real exposure is there. Out of scope here, but it is the next question a
   security-minded buyer asks.
10. Cost and region of any KMS: **unverified**, to be priced only if a trigger fires.

## References

- Code: `genos-api/origin/services/crypto.py`, `blind_index.py`,
  `management/commands/rotate_field_keys.py`, `models/chat/unified_models.py`,
  `models/task/task_models.py`, `models/note/*`, `services/retention.py`,
  `services/account_deletion.py`, `services/task_cache.py`,
  `search_engine/index_config.py`; `genos-collab/server.js`, `access.js`,
  `bodyReplace.js`.
- Docs: [`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md) §3.1–3.2,
  [`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md),
  [`BACKUP_RESTORE.md`](BACKUP_RESTORE.md) §1, §5, §8,
  [`CROSS_TEAM_SHARING.md`](CROSS_TEAM_SHARING.md).
- Open PR genos-docs #137 (`operations/MIP-617_CLOSEOUT.md`): the MIP-773
  backup and escrow requirements. Not yet on `main`, so not linked.
- Tasks: MIP-617, MIP-618, MIP-619, MIP-623.
