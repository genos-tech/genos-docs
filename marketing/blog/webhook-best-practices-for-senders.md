# Webhook best practices for the sender: what to build, and what our tests missed

## Article body

```flow
Save an event to an outbox
A worker sends it, signed
Retry with a delay
Stop after repeated failures
```

A customer asks for webhooks: "tell our system when a task is created". A first version is a POST at the end of the request. Then their server is slow, and your page is slow. Their server is down, and the event is gone.

## Write the event down, send it later

Put each event in a table, an **outbox**, and let a worker send it. A slow receiver now slows only the worker.

Where you write that row matters. This program saves a task and its event in two ways and crashes in the middle:

```python
import sqlite3

def fresh():
    db = sqlite3.connect(":memory:")
    db.execute("CREATE TABLE task (id INTEGER PRIMARY KEY, title TEXT)")
    db.execute("CREATE TABLE outbox (id INTEGER PRIMARY KEY, event TEXT)")
    return db

class Crash(Exception):
    pass

def after_commit(db, crash):
    with db:  # transaction 1: the change
        db.execute("INSERT INTO task (title) VALUES ('Ship it')")
    if crash:
        raise Crash  # a deploy, a timeout, a full disk
    with db:  # transaction 2: the event
        db.execute("INSERT INTO outbox (event) VALUES ('task.created')")

def same_transaction(db, crash):
    with db:  # one transaction: both or neither
        db.execute("INSERT INTO task (title) VALUES ('Ship it')")
        if crash:
            raise Crash
        db.execute("INSERT INTO outbox (event) VALUES ('task.created')")

for write in (after_commit, same_transaction):
    db = fresh()
    try:
        write(db, crash=True)
    except Crash:
        pass
    tasks = db.execute("SELECT COUNT(*) FROM task").fetchone()[0]
    events = db.execute("SELECT COUNT(*) FROM outbox").fetchone()[0]
    print(f"{write.__name__:17} tasks={tasks} events={events}")
```

It prints:

```text
after_commit      tasks=1 events=0
same_transaction  tasks=0 events=0
```

The first version keeps the task and loses the event, and nothing retries what was never written. The second keeps both or neither. This is the [transactional outbox](https://microservices.io/patterns/data/transactional-outbox.html).

We have to be honest here: ours is written just **after** the commit. A failure to queue never breaks the user's save, but that event is lost. We log a failed write; a crash between the two leaves no log line at all. If your receivers must not miss one, use the same transaction.

## Sign what you send

Sign the time together with the body, with a secret each receiver has. Without the time, a copied request stays valid forever. The receiver checks it like this:

```python
import hashlib, hmac, time

def verify(secret: str, timestamp: str, body: bytes, signature: str) -> bool:
    try:
        sent_at = int(timestamp)
    except (TypeError, ValueError):
        return False
    expected = hmac.new(secret.encode(), f"{timestamp}.".encode() + body, hashlib.sha256)
    fresh = abs(time.time() - sent_at) < 300
    return fresh and hmac.compare_digest(
        f"sha256={expected.hexdigest()}".encode(), (signature or "").encode()
    )
```

Use the raw bytes of the body, not JSON that you parsed and wrote again.

## Expect the same event twice

A reply can be lost after the receiver did the work, and you will send again. Give each delivery an ID that stays the same across retries, and tell receivers to skip an ID they have seen.

Retry with a growing delay. We make five attempts and wait 1, 2, 4 and 8 minutes between them. After 10 failed attempts in a row we switch the endpoint off, so a dead address does not collect retries for weeks.

## A webhook URL is a request to your own network

The customer chooses where your server connects. Require HTTPS. Refuse private, loopback and link-local addresses. Look the name up once and connect to the address you checked, because a second lookup can give another answer. Do not follow redirects.

## Test the contract, not only the code

Our tests covered permissions well and shape badly. When we added tests that compare the exact set of fields and send wrong types, negative numbers and huge numbers to every parameter, they found eight requests that got a server error (500) instead of a clear message. All eight are fixed. Our first tests had also let `created_at: null` through on chat and comment events: the code read a field name that did not exist and quietly used nothing.

So: assert the exact keys, assert that important values are not null, and feed every parameter something silly.

*We built this for [Genos](https://genosai.dev), a workspace for chat, tasks and notes. Drafted with AI assistance; the outbox program was run before publishing.*
