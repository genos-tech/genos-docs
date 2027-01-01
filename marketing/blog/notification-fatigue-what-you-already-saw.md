# Notification fatigue starts with what you already saw

## Article body

```flow
A message arrives
Is it on their screen right now?
Yes: no new entry for them
Not sure: notify
```

Two people are chatting. Messages fly back and forth. Then one opens the activity list and finds every one of those messages listed as new. Nothing was missed. Each one was filed.

Do this often enough and people stop opening the list, and the one thing they did miss is in it.

## The question a notification list should answer

Not "what happened?" but "what happened that you may not have seen?" To answer it, you need one more fact about each recipient: what is on their screen.

"Online" is not enough. "The app is open" is not enough. A reply inside a thread is not seen by somebody looking at the channel around it. Name the exact place where the item is read: this channel, this thread, this task.

## Keep the claim short-lived

The page reports the place it is showing and reports again while it stays visible. The server trusts that for a short time only. In Genos the web page reports every 45 seconds and a report lasts 90. A hidden tab or another conversation takes the claim back.

```python
TTL = 90  # seconds a "I am looking at this" claim stays valid

claims = {}  # (person, surface) -> time of the last report

def looking_at(person, surface, now):
    claims[(person, surface)] = now

def should_file(person, surface, now):
    seen = claims.get((person, surface))
    if seen is None or now - seen > TTL:
        return True   # unknown or stale: notify
    return False      # it is on their screen right now

looking_at("ana", "thread:42", now=1000)
for person, surface, now in [
    ("ana", "thread:42", 1030),    # watching the thread
    ("ana", "channel:7", 1030),    # the channel around it, not open
    ("ben", "thread:42", 1030),    # somebody else
    ("ana", "thread:42", 1200),    # the tab went quiet
]:
    print(f"{person} {surface:10} t={now}  notify={should_file(person, surface, now)}")
```

It prints:

```text
ana thread:42  t=1030  notify=False
ana channel:7  t=1030  notify=True
ben thread:42  t=1030  notify=True
ana thread:42  t=1200  notify=True
```

## Four rules

1. **Decide per person.** One viewer does not silence the other members.
2. **When unsure, notify.** A late report, a lost cache, an old client: all of these mean "not seen". An extra entry is a small cost. A missing one is lost for good.
3. **Do not relabel.** If you drop the mention because the thread is open, do not let a later step add the same message again as a "reply".
4. **Keep what is a record.** "This task is now yours" may deserve an entry even if you watched it happen.

## What this does not do

A place on screen is not attention. Somebody can look away. That is why the claim only removes a duplicate entry in a list, and the message stays where it was.

It also does not fix the other cause of fatigue: events nobody needed to hear about. Cut those first.

*We built this into [Genos](https://genosai.dev), a workspace for chat, tasks and notes. Drafted with AI assistance; the program was run before publishing.*
