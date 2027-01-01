# Multi-tenant sharing: how to share one project with another company

## Article body

```flow
Two teams agree to work together
One shares one project
The other accepts and adds its people
Either side can stop
```

Your app has tenants, and every query filters by tenant. Then a customer asks: "Can our agency work in this one project?" Making the agency members of the customer's tenant gives away far too much. Here is what we learned building the other way.

## A connection grants nothing

Keep two records. A **connection** says two tenants agreed to talk. A **grant** says tenant B may take part in one object of tenant A, up to one role. Neither one gives anybody access.

## Write the ordinary permission row

When B adds a person to the shared project, write the same membership row your app already uses. Every existing check keeps working: tasks, files, search. You do not get a second permission language.

The price: nothing reads the grant when data is read. **Stopping a share must delete those rows.** Setting the grant to "revoked" while the rows stay revokes nothing. Also close what is already open, such as a live socket connection, or it keeps receiving.

## Take the owner from the object, not from the request

Most endpoints take a tenant id from the client and use it twice: to check the person, and to filter rows. A guest sends their own tenant, asks for your project, and gets an empty list.

Fix it in one place: first check that this person may reach the object, then use the object's owner for the query. It is a substitution, never a grant. A person who fails the check changes nothing.

## Fix the lists too

A project that opens by link but is missing from the sidebar looks broken. Each list becomes "what I normally see" plus "what is shared with me, where I am a participant". The second part is per person, not per connected company.

## The bug that authorization tests miss: offline copies

If your client keeps a local copy and asks only "what changed since last time", a project shared today is missing all rows older than the last sync. Nothing changed, so nothing is sent.

```python
import sqlite3

db = sqlite3.connect(":memory:")
db.executescript("""
CREATE TABLE task (id INTEGER PRIMARY KEY, project TEXT, updated INTEGER);
CREATE TABLE member (project TEXT, person TEXT);
INSERT INTO task VALUES (1, 'site', 10), (2, 'site', 20), (3, 'site', 30);
""")

def visible(person, since=0):
    return db.execute("""
        SELECT t.id FROM task t JOIN member m ON m.project = t.project
        WHERE m.person = ? AND t.updated > ?""", (person, since)).fetchall()

def held_by_server(person):
    return db.execute("""
        SELECT COUNT(*), COALESCE(SUM(t.id), 0) FROM task t
        JOIN member m ON m.project = t.project WHERE m.person = ?""", (person,)).fetchone()

store, checkpoint = set(), 0

def sync(now):
    global checkpoint
    store.update(i for (i,) in visible("guest", since=checkpoint))
    checkpoint = now

sync(now=50)                                   # before the share: nothing
db.execute("INSERT INTO member VALUES ('site', 'guest')")
db.execute("UPDATE task SET updated = 60 WHERE id = 3")
sync(now=70)
print("guest holds", sorted(store), "- server says (count, sum of ids):", held_by_server("guest"))

if (len(store), sum(store)) != held_by_server("guest"):
    store.clear()                               # drop stale rows too
    checkpoint = 0                              # then ask for the full list
    sync(now=80)
print("after the check, guest holds", sorted(store))
```

It prints:

```text
guest holds [3] - server says (count, sum of ids): (3, 6)
after the check, guest holds [1, 2, 3]
```

Send with each change list how many rows the client should hold. Send the sum of their ids too: one stale row and one missing row still give the right count. This catches most gaps, not every one.

## Write these tests

- A connected company with no share sees nothing.
- After a share stops, the guest gets the same answer as a stranger.
- A guest cannot add people from a third company.
- A guest who synced before the share gets the old rows.

*We built this for [Genos](https://genosai.dev), a workspace for chat, tasks and notes. [How sharing works for users](/blog/cross-team-sharing-authorization). Drafted with AI assistance; the program was run before publishing.*
