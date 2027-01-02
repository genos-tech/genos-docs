# GraphRAG vs RAG: when the missing fact is a database row, not an embedding

## Article body

```flow
Search finds the task you named
The task that waits on it shares no words
The link is a row in a table
Walk that table after search
```

Somebody asks their assistant: "What waits for the animation library?" Search finds the library task. It does not find the accessibility check that cannot start until the header is built, and the header cannot start until the library is chosen. Nothing in that task's text mentions animation.

A better embedding model does not fix this. The fact is not in the text. It is a row that says "this blocks that".

## What people mean by GraphRAG

[Microsoft's GraphRAG](https://microsoft.github.io/graphrag/) starts from raw text: a language model extracts a knowledge graph from it and groups it into communities. That is useful when the relations exist only in prose.

Often they do not. Your application already stores them: task dependencies, parent and child, "made from this message", "replaces this document". You can use those rows directly, with no model and no new database.

## See it in thirty lines

The same question, first by text alone, then with a walk along the dependency table. It needs only Python.

```python
import sqlite3

db = sqlite3.connect(":memory:")
db.executescript("""
CREATE TABLE task (id INTEGER PRIMARY KEY, title TEXT, team TEXT);
CREATE TABLE dependency (blocker INTEGER, blocked INTEGER);
INSERT INTO task VALUES
  (1, 'Try the new animation library', 'web'),
  (2, 'Build the landing page header', 'web'),
  (3, 'Accessibility check before release', 'web'),
  (4, 'Renew the office coffee contract', 'web');
INSERT INTO dependency VALUES (1, 2), (2, 3);
""")

def text_search(query):
    words = set(query.lower().split())
    rows = db.execute("SELECT id, title FROM task WHERE team = 'web'")
    return [i for i, title in rows if words & set(title.lower().split())]

def walk(seeds, max_hops):
    marks = ",".join("?" * len(seeds))
    rows = db.execute(f"""
        WITH RECURSIVE reach(id, hops) AS (
            SELECT id, 0 FROM task WHERE id IN ({marks})
            UNION
            SELECT d.blocked, r.hops + 1
            FROM dependency d JOIN reach r ON d.blocker = r.id
            WHERE r.hops < ?
        )
        SELECT t.title, MIN(r.hops) FROM reach r JOIN task t ON t.id = r.id
        WHERE t.team = 'web'          -- the same access filter as search
        GROUP BY t.id ORDER BY 2
    """, (*seeds, max_hops))
    return rows.fetchall()

# The question: "what waits for the animation library?"
hits = text_search("animation library")
print("text search found:", len(hits), "task")
for hops in (1, 2):
    print(f"walk up to {hops} hop(s):")
    for title, distance in walk(hits, hops):
        print(f"  {distance}  {title}")
```

It prints:

```text
text search found: 1 task
walk up to 1 hop(s):
  0  Try the new animation library
  1  Build the landing page header
walk up to 2 hop(s):
  0  Try the new animation library
  1  Build the landing page header
  2  Accessibility check before release
```

One hop is not enough here. Two hops find the check. Your data decides how far to walk, so write the test question first and then choose the number.

## Five rules we follow

1. **Walk after search, not instead of it.** Text and vector search pick the starting points. The walk only adds their neighbours.
2. **Start only from a real match.** Without a cut-off, vector search returns the nearest items even for nonsense. If the walk starts there, one wrong hit brings a cluster of related wrong hits that looks convincing. We start only from results that the keyword search also found. The price: a question in another language than the task can miss.
3. **Set limits.** We take at most 5 starting tasks, walk at most 2 hops, add at most 5 neighbours and lower the score at each hop.
4. **Apply the same access filter.** "A blocks a task you may not see" already tells you something. Fetch every neighbour through the filter that search uses, never straight from the edge table.
5. **Let it fail quietly.** If fetching the neighbours fails, return the normal results. We also skip the walk while a person is still typing in the search box.

## When this is not enough

It only knows the relations you stored. If the reason a task exists was said in a meeting and never linked, no walk will find it. It also does not replace a direct question: for "what blocks task 12?", give your assistant a tool that reads the table.

Before you tune another model, ask one thing: **is the relation anywhere the retriever can see?**

*We use this in [Genos](https://genosai.dev), a workspace for chat, tasks and notes. It walks task dependencies only, not every kind of link. Drafted with AI assistance; the program was run before publishing.*
