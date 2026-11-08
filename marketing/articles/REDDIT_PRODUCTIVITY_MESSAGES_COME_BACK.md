# Reddit — r/productivity discussion post (EN)

## Posting notes

- **Subreddit**: r/productivity. Check the current promotion, survey, and link
  rules before posting; they may require approval or prohibit this entirely.
- The creator disclosure belongs in the post, not in a later comment. If that
  makes the post ineligible under the rules, do not post it there.
- Do not put a product link in the body. If someone asks, share one link only
  when the rules allow it.
- Keep the discussion on the reminder workflow. This is not a disguised launch
  post for the rest of the product.

## Title

Should a saved chat message have a due time, or should it become a task?

### Alternatives

1. What do you do with a message that matters later, but not now?
2. A saved-message list still depends on remembering to check it. What works better?

## Post body

---

Disclosure: I am building a workspace called Genos, and I recently shipped this
workflow in it. I am asking because I am not convinced I chose the right
abstraction.

The case is simple: a message needs action later. Saving or flagging it preserves
the message, but the list is passive. Turning it into a task gives it a due date,
but now there are two objects and the task may lose the surrounding conversation.

I treated the reminder as part of the message flag:

1. Add a time to the original message.
2. Keep it visible as a flagged item before the time arrives.
3. At that time, send Web Push and create an Inbox activity that links back to the
   message.
4. If the flag is completed or removed first, cancel the pending reminder.

That behavior is shipped. The broader product is still early and web-only.

The trade-off I want criticism on: should "remind me about this message" stay a
message-level action, or should every reminder create a real task with ownership,
status, and a due date?

For people who have a system that survives a busy week: what do you use, and where
does it fail? Also, should a reminder fire while you already have that conversation
open, or should presence suppress it?

---

## Optional reply if someone asks for the product

Use only if links are allowed:

> I built the workflow in Genos. There is a no-login demo at
> <https://genosai.dev>. It is early and web-only. The relevant behavior is the
> message flag/reminder flow; no signup is needed to inspect the product.
