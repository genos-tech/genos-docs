# Support runbook: lost phone and lost recovery codes (two-step verification)

For the day someone writes "I lost my phone and my recovery codes, I cannot sign in."
The one tool is `python manage.py operator_mfa_reset` (genos-api, MIP-2239). Design and
why the second factor is built this way: [`AUTH_SECURITY_PLAN.md`](AUTH_SECURITY_PLAN.md)
§4. Cutting a person off instead: [`INCIDENT_RESPONSE.md`](INCIDENT_RESPONSE.md) §5.2.

This page is the policy half of [`AUTH_SECURITY_PLAN.md`](AUTH_SECURITY_PLAN.md) §4.5:
resetting two-step verification hands the account to whoever asks, so the command does
the reset and records it, and **this page decides who may ask**. No answer to "prove
identity how?" is a social-engineering hole.

## Decision for Ken (open: this PR stays DRAFT until you confirm)

How does support prove the person is the account holder before running the reset? The
steps below use **Option A**. If you pick B or C, only §2 changes.

| | Rule | Strong when | Weak when | Cost |
| --- | --- | --- | --- | --- |
| **A (recommended)** | A reply **from the address on file** to a message we send there, **plus one fact only the owner can know** that support checks inside Genos (for example the title of a recent private task or note they made, or the name of a team they belong to and when they joined). Two independent proofs, no call needed. | The attacker has the password but not the mailbox (the usual case: a reused password). | The attacker has the mailbox too. Then they can already reset the password, so two-step verification was the only thing left; the shared fact is the second barrier. | A few minutes by email, works across time zones. |
| **B** | A. **Plus a live video call** where the person shows a government ID matching the name on the account, for **admin or owner** accounts (people who can reach other people's data). Members stay on A. | Takeover of a high-privilege account. | Needs a second person on our side to be sure the ID is real; we are one operator today. | Slow; a call for every admin. |
| **C** | **Reset only by the team owner or admin** for members of a team, and only the owner of the account itself needs A. Support never decides alone for a member. | Teams where an admin knows the member. | A personal account has no admin; an owner locked out has nobody. | Needs an in-app path that does not exist yet. |

Why A: it is the proportionate rule for one operator. It costs the account holder little,
it needs the attacker to beat two unrelated barriers, and it can be run today without new
code. B adds a call only where the damage is largest; consider it once there is a second
operator ([`INCIDENT_RESPONSE.md`](INCIDENT_RESPONSE.md) §1, and the single-operator gap in
`compliance/11-business-continuity.md`).

Whichever you pick, record it in a "Decision: ..." note on
[#MIP-2291](task:3383) and replace this section with the one-line rule.

## 1. When this applies, and when it does not

| The person says | Do this |
| --- | --- |
| Lost the phone **and** the recovery codes | This runbook. |
| Lost the phone but still has a recovery code | No operator needed: sign in with a recovery code (one code, once), then Settings → Security to set up a new device and new codes. |
| Is locked out after wrong codes | The lock is per account, 15 minutes after five wrong codes in a row and doubling with each further wrong one, 24 hours at most. While it lasts, **nothing is checked, not even a right code**. Waiting it out is enough if they have a code. If they have none, only this reset clears it. |
| Forgot the password | Not this. Normal password reset. It does not remove two-step verification. |
| Signs in with Google or GitHub | Not this. Two-step verification is for password sign-in only; their provider handles theirs. |
| Says they never turned it on | Check first (§3): a person without it has nothing to reset. |

If you suspect someone else is trying to enter the account (several wrong codes the person
did not make, a request that does not match what we know), **do not reset**: treat it as
an incident ([`INCIDENT_RESPONSE.md`](INCIDENT_RESPONSE.md) §3) and, if needed, cut the
account off (§5.2 there).

## 2. Prove identity first (Option A)

Never reset from a chat message, a social profile, a phone number, or an email that arrives
from a different address. Do all of it in order:

1. **Do not ask for the password, a code, a recovery code or a secret.** Support never needs
   them and never accepts them if offered. If the person pastes one, tell them it is
   unnecessary and do not store it.
2. **Find the account** (§3) from the address the person wrote from. If the request did not
   come from an address on file, reply to the address **on file** only, never to the one
   that wrote in.
3. **Send a proof request to the address on file**, saying only that someone asked for a
   two-step verification reset and that the holder should reply from that mailbox, with
   the answer to one question. Do not put the account's details in the message.
4. **Ask one fact only the owner knows**, chosen by you from what you can see in Genos for
   that account (not from the person). Examples: the title of a task or note they
   created in the last month, the name of a team and about when they joined. Do not
   offer choices; do not accept a guess that was prompted.
5. **Both must match**, from the same mailbox, within 24 hours. One wrong answer: do not
   reset, do not hint; ask a second, different fact once. A second wrong answer ends the
   request: tell them to write again after thinking it over, and note it (§6).
6. Under Option A the rule is the same for every role; the `--reason` says whether the
   person is a member or a team owner or admin.

Keep the proof out of the audit row: only the *method* goes in `--reason` (§4).

## 3. Find the user id without printing an address

The command takes a user id (a UUID). Print the id only, never the email, name or anything
else. Run this in the api container ([`INCIDENT_RESPONSE.md`](INCIDENT_RESPONSE.md) §5 for how to
get a shell; `railway ssh --service backend-django`):

```
python manage.py shell -c "from origin.models.common.user_models import CustomUser as U; print(list(U.objects.with_email('<the address on file>').values_list('id', flat=True)))"
```

`with_email` is the only way to find a user by address (the column is encrypted; a plain
`email=` filter matches nothing and raises nothing). Expect exactly one id. Zero: the person used another address; ask which, do not guess.
More than one: stop and investigate. Whether the person has two-step verification on is
shown by the command itself in the dry run (§4): if it says "two-factor is not set up;
nothing to do", they do not, and the sign-in problem is something else.

The address is typed in your shell, so it is in your shell history and the terminal log:
do not paste it anywhere else (task, chat, PR) and do not use it in `--reason`.

## 4. Reset

Always the dry run first. It changes and records nothing:

```
python manage.py operator_mfa_reset <user_id> --reason "<see below>" --dry-run
```

Expected output: `[dry-run] user <id>: delete the secret and N recovery code(s).` Check
that N looks right (10 if none used). Then run the same line without `--dry-run`. It
prints `recorded as security event <id>`.

**`--reason`** (required, 1000 characters at most, and it refuses an `@`): what and how,
never the proof itself. Good: `lost phone and codes; proof: reply from address on file +
one account fact, checked 2026-11-24 by <your name>; member`. Bad: an address, a code,
the fact the person gave. The operator recorded by the command is the container's OS user,
often `root` on Railway, so **put your own name in `--reason`**.

What the command does, and does not do:

- Deletes the secret and every recovery code in **one transaction with the audit row**
  (`SecurityEvent`, action `operator.mfa_reset`, source `operator`). If the audit row
  cannot be written, nothing changes and it says so (look for `security.event write
  failed` in the logs, then run it again). **No audit row, no reset.**
- Clears the lock as a side effect (the lock lives on the row it deletes).
- Does **not** sign anyone out and does **not** touch the password. If the person also
  thinks someone has the password, they should reset it too, or you cut the account off
  ([`INCIDENT_RESPONSE.md`](INCIDENT_RESPONSE.md) §5.2).
- Is safe to run twice: an account without two-step verification writes nothing.

## 5. What the person is told afterwards

Send it to the address on file, in your own words, with these points:

- Two-step verification is now **off** for the account; sign in with the password alone.
- **Turn it on again now** from Settings → Security, scan the new QR code, and **save
  the new recovery codes somewhere other than the phone** (a password manager). They are
  shown once.
- If they did not ask for this, or notice a sign-in they do not recognise, write back at
  once.
- Nothing else about their data changed.

Do not send the user id, the security event id or any detail of how the check was done.

## 6. Record

- A comment on the support ticket or task (a link, not the proof): date, the method used
  (A), the security event id from §4, who ran it. **No address, no proof, no codes.**
- A refused request is recorded the same way (date, reason it failed), so a second
  attempt can be seen.
- The audit trail itself is the `SecurityEvent` row (`operator.mfa_reset`); its metadata
  holds your reason and counts, never the secret or a code.

## 7. Known gaps

- One operator proves identity and runs the command: nobody checks the check
  (MIP-2248, `compliance/11-business-continuity.md`).
- The command trusts the OS user for the operator name: your name in `--reason` is the
  real record.
- Shell history keeps the address you typed in §3.
- The command sends the person no email (it only writes the audit row), so §5 is by
  hand. A notification from the api itself would close the gap where a takeover goes
  unseen.
