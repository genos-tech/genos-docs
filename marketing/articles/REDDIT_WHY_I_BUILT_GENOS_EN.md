# Reddit — Personal build post about why I made Genos

## Posting notes

- Best suited to r/SideProject or another community that allows transparent build posts.
- Re-check the community's current self-promotion, link, flair, and account-age rules before posting.
- Keep the disclosure at the top. If links are not allowed, remove the URL rather than disguising it.
- A single screenshot showing a chat thread linked to a task would support this post well.

## Recommended title

I built Genos because I was tired of finding the task but not the reason behind it

### Alternative titles

1. I kept losing the context between chat, tasks, and notes, so I built a workspace around the links
2. Built a web MVP where a task can point back to the discussion that created it
3. I was tired of asking “where was that decided?” so I built Genos

## Post body

---

Disclosure first: I built this. I am the solo developer behind **Genos**.

The problem came from my own work.

I could usually find the task I needed. What I could not always find was the reason behind it.

The task said what to do. The decision was in a chat thread. The supporting details were in a note. A later message changed one assumption. Another task was blocking it, but that dependency was mentioned somewhere else.

Nothing had been deleted. I still had to reconstruct the story before I could continue confidently.

That was the pain I wanted to solve.

Genos puts chat, tasks, milestones, and notes in one workspace, but the point is not just “fewer apps.” The point is to keep the transitions connected:

- A task or milestone can stay linked to the chat thread that created it.
- A note can be created from a task without becoming another loose pasted URL.
- Task dependencies can be viewed as a graph instead of only a flat list.
- Spotlight can search across the workspace from one place.
- The built-in AI can answer across chat, tasks, and notes and return links to the source material.

The AI part is useful, but I do not think AI search alone solves the problem.

If the software never stored that a particular discussion created a particular task, the AI has to guess the relationship from similar words and timestamps. It may guess correctly, but that is different from knowing.

So the product idea is: capture important relationships when the work crosses a boundary, instead of trying to reconstruct all of them later.

Honest status: Genos is still an MVP and currently browser-based. The AI needs more improvement. I also want to build a useful project dashboard that becomes the first page people open in the morning to see priorities, progress, changes, and blockers, but that part is still roadmap work.

There is a no-login demo, and the free plan does not require a card:

<https://genosai.dev>

The feedback I am looking for is very specific:

**Where does context break most often in your current workflow?**

Is it when a chat decision becomes a task, when a task produces documentation, when dependencies become difficult to see, or when you have to prepare the same status update again?

Also, what would stop you from moving even one workflow from separate chat/docs/task tools into a connected workspace? Critical answers are useful; I am trying to understand whether this pain is strong enough to justify a new product.

---
