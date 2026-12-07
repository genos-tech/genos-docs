# Support runbook: lost phone and lost recovery codes (two-step verification)

For the day someone writes "I lost my phone and my recovery codes, I cannot sign in."
The one tool is `python manage.py operator_mfa_reset` (genos-api, MIP-2239). Design and
why the second factor is built this way: [`AUTH_SECURITY_PLAN.md`](AUTH_SECURITY_PLAN.md)
§4. Cutting a person off instead: [`INCIDENT_RESPONSE.md`](INCIDENT_RESPONSE.md) §5.2.

This page is the policy half of [`AUTH_SECURITY_PLAN.md`](AUTH_SECURITY_PLAN.md) §4.5:
resetting two-step verification hands the account to whoever asks, so the command does
the reset and records it, and **this page decides who may ask**. No answer to "prove
identity how?" is a social-engineering hole.

## Rule (decided by Ken, 2026-11-24)

**Rule A:** reset only when the request comes from the address on file **and** the person correctly answers one account fact that support checks inside Genos (§2). Reasons and the alternatives not chosen (B: plus a video call with ID for admins and owners; C: reset by the team admin): [#Decision: lost-phone 2FA reset identity proof = rule A](note:task:336). Revisit B or C when there are admin accounts outside Ken's team.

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

## 1a. A lost device that held a passkey

Passkeys are on in production since 2026-12-07 (switch `PASSKEYS_ENABLED`; how they
work: [`AUTH_SECURITY_PLAN.md`](AUTH_SECURITY_PLAN.md) §4.8). If the switch is turned
off, the Passkeys section is hidden. Using the passkey needs the device's own unlock,
but remove it anyway.

**The person can still get in** (another signed-in session, the password,
Google/GitHub, or a synced passkey on a new device signed in to the same password
manager):

1. Settings → Security → Passkeys → the lost device's row → **Remove**. It asks
   "Confirm it's you".
2. Removing a passkey does **not** sign the lost device out. A password reset ends
   every session (and every API key and AI-app connection). Google/GitHub
   accounts have no reset: if the device may be in someone's hands, treat it as an
   incident ([`INCIDENT_RESPONSE.md`](INCIDENT_RESPONSE.md) §5.2).
3. Delete the passkey from the password manager too, if it synced there.

**No session is left and the password is forgotten:**

1. Password reset (the normal "Forgot password?" link). It ends every session. It
   does **not** remove passkeys and does not turn two-step verification off.
2. Passkeys added in the 7 days before the reset are **paused**; older ones keep
   working. So review the whole list.
3. Sign in, open Settings → Security → Passkeys: remove the lost device's passkey
   and any they do not recognise; choose **Confirm** (new password) on a paused
   one they added.
4. Two-step verification still applies. No phone and no recovery code: continue
   with this runbook (§2).

**Operator removal** (only after §2, and only when the person cannot remove them):
use the command in §4 with one of two flags. Both remove **every** passkey of the
person.

| The person | Flag |
| --- | --- |
| Still has the authenticator app or a recovery code, or never turned two-step verification on | `--passkeys-only`: two-step verification and the recovery codes stay as they are. |
| Has lost those too | `--passkeys`: also turns two-step verification off, if it is on. |

Use `--passkeys-only` unless they have lost their codes. The two flags cannot be
combined. The command sends no email, so tell the person that their passkeys are
gone and must be added again (with `--passkeys`, also the points in §5).

## 2. Prove identity first (rule A)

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
6. Under rule A the rule is the same for every role; the `--reason` says whether the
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
that N looks right (10 if none used). With `--passkeys` (§1a) the line also says
`and remove M passkey(s)`; with no two-step verification set up it names only the
passkeys. With `--passkeys-only` the line is
`[dry-run] user <id>: remove M passkey(s); two-factor is left as it is.` Then run the
same line without `--dry-run`. It prints `recorded as security event <id>`.

**`--reason`** (required, 1000 characters at most, and it refuses an `@`): what and how,
never the proof itself. Good: `lost phone and codes; proof: reply from address on file +
one account fact, checked 2026-11-24 by <your name>; member`. Bad: an address, a code,
the fact the person gave. The operator recorded by the command is the container's OS user,
often `root` on Railway, so **put your own name in `--reason`**.

What the command does, and does not do (without `--passkeys-only`, which deletes only
the passkeys, with the same transaction, audit row and no sign-out; its audit row says
`passkeys_only`):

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
