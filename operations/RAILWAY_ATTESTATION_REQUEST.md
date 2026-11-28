# Railway security attestation: the request, and what to do with the answer

Written 2026-11-24 for MIP-2245 (milestone MIP-2200, decision D9, approved by Ken 2026-11-24).
**Ken sends the request** (it needs his Railway login and speaks for the company). Nothing here has been sent.

## 1. Why

Customer content (messages, tasks, notes, AI history, Yjs documents) is plaintext
in Postgres and on the media volume, and relies on Railway's disk and backup
encryption. Until 2026-11-24 the only evidence was a forum answer
(MIP-756). Every certification (SOC 2, ISO 27001) and buyer questionnaire asks
for it, and our controls will rely on Railway as a subprocessor.

## 2. What Railway already states in writing (read 2026-11-24)

Source: <https://docs.railway.com/enterprise/security> (no visible page date) and
<https://trust.railway.com/>. Quotes are short; the rest is paraphrase.

| Topic | What the page says |
| --- | --- |
| Encryption at rest | "All data stored on Railway is encrypted at rest with AES-256 in every region." Covers volumes, volume backups, point-in-time recovery archives, storage buckets and environment variables |
| Keys | "Railway manages the encryption keys." Environment variables are envelope encrypted |
| Backups | "Backups and archives are encrypted at rest." |
| SOC 2 | "the platform is SOC 2 Type II compliant." The SOC 2 report, the HIPAA report and the penetration test report "are available after you request access" |
| SOC 3 | Downloadable from the Trust Center without signing in |
| Penetration test | An independent firm tests the platform every quarter; the report is in the Trust Center |
| Other | HIPAA BAA (Enterprise), DPA (self-service), EU-US and Swiss-US DPF. No ISO certification mentioned |
| Contacts | Docs: `bugbounty@railway.com` (vulnerabilities), `privacy@railway.com` (privacy). The Trust Center "Report issue" button uses `bugbounty@railway.app`: a different domain, unverified |

This is a published statement, which is better than the forum answer. It is **not**
yet a report we can hand an auditor: the SOC 2 period, scope and any exceptions
are unknown, and the page does not say whether a backup taken from a
volume is encrypted with a separate key.

## 3. How to send it

1. Open <https://trust.railway.com/> signed in as the account owner, press **Get access** for the SOC 2 report (and the penetration test summary), using the company name and the owner email.
2. If an NDA is shown, read it. Signing is Ken's call: it usually forbids sharing the report, so it can be shown to an auditor but not quoted publicly.
3. Send the message below through the Trust Center **Ask for information** button, or from the Railway dashboard help form (<https://help.railway.com>), whichever accepts text. Ask for a reply in writing.
4. Note the send date on MIP-2245 and set a reminder for 14 days later.

## 4. The message (draft for Ken to edit and send)

> Subject: Request for SOC 2 Type II report and written confirmation of encryption at rest
>
> Hello Railway security team,
>
> We run our production service (a team collaboration product holding customer
> messages, tasks and notes) on Railway: one project with Postgres and Redis
> plugins, volumes, and several services. We are preparing a security
> questionnaire and a SOC 2 / ISO 27001 programme, and we list Railway as a
> subprocessor. Please could you:
>
> 1. Grant access to your current **SOC 2 Type II report** (and the latest
>    penetration test summary), and tell us under which terms we may share it
>    with our auditor and with customers who ask.
> 2. Confirm in writing, for **our project's Postgres volume, the volume
>    backups and point-in-time archives, and the application volume**:
>    a. they are encrypted at rest (your docs say AES-256);
>    b. whether encryption is per volume or per customer, and who holds the keys;
>    c. whether a backup is encrypted with the same key as its volume;
>    d. how a deleted volume and its backups are erased, and how long that takes.
> 3. State which **region** our Postgres, Redis and volumes run in, and which
>    sub-processors store or process data for the service.
> 4. State your **backup retention** (daily and weekly) and your **log retention**.
> 5. Say whether a security incident affecting our project would be notified
>    to us, how fast, and to which address (relating to the 2026-10-21 disclosure,
>    we want the contact on record).
>
> Our account owner is the sender of this message. Thank you.

Do **not** include secrets, variable names, customer data or counts in the message.

## 5. What to do with the answer

| Answer | Do this |
| --- | --- |
| SOC 2 Type II report received | Store it **outside the repos** (the owner's password manager or encrypted storage), never in git. Record only: report period, issue date, auditor, scope line, exceptions yes/no, in `ASSET_INVENTORY.md` §3 and `compliance/07-vendor-management.md`. Read the **complementary user entity controls** section and add each as a line in `compliance/CONTROLS.md`. Set the next review for the day the report expires (reports last 12 months). |
| Written yes on volumes and backups | Quote it with date and source in `ASSET_INVENTORY.md` §3 (rows for Postgres, media volume) and `BACKUP_RESTORE.md` §6; change `TBD` to the fact. Keep the email in the evidence store. Update `RISK_REGISTER.md` R-10 and R-16 and the Decision note "Encryption at rest": risk accepted, no app-level content encryption now (it would break search, the agent and Yjs; MIP-623 and `ENVELOPE_ENCRYPTION_BYOK_RESEARCH.md` hold the research). Review again with the next report. |
| Yes, but Railway holds the keys and it is a platform default only | Same as above, and record that a Railway insider or account takeover reads content. That is why account protection (MIP-2280, MIP-2239) and secret rotation (MIP-791) come first. |
| No, or "volumes only, backups not" | Stop. Tell Ken the same day. Options: (a) encrypt dumps before they leave Railway and drop reliance on Railway backups for content (MIP-773, MIP-2248); (b) move Postgres to a managed database with encryption at rest and customer-managed keys. Record the decision in a Decision note and update R-16 to High. |
| No reply in 14 days | Send once more; then cite the public docs page as the evidence, label it "vendor statement, not audited" and keep the task Pending with the date. |
| Region or retention differs from our assumptions | Update `SUBPROCESSORS.md` (Q-REGION-DB), `INCIDENT_RESPONSE.md` §7 and the privacy policy inputs, and tell counsel. |

## 6. Evidence checklist for the task

- [ ] Request sent: date, channel, copy of the message (without secrets)
- [ ] Railway reply: date, quoted lines, sender
- [ ] SOC 2 period and scope recorded (if received)
- [ ] ASSET_INVENTORY and BACKUP_RESTORE `TBD` rows updated
- [ ] Decision note "Decision: encryption at rest" written
