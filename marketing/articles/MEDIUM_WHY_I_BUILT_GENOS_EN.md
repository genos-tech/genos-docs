# Medium — Why I Built Genos

## Publishing notes

- **Recommended title**: I Built Genos Because I Was Tired of Reconstructing My Own Work
- **Subtitle**: The information was never missing. The connections between it were.
- **Alternative titles**:
  1. The Task Was Easy to Find. The Reason Behind It Was Not.
  2. I Was Tired of Asking, “Where Was That Decided?” So I Built Genos.
  3. Work Does Not Happen in Separate Apps. Why Should Its Context?
- **Suggested tags**: Productivity, Artificial Intelligence, SaaS, Side Project, Future Of Work
- Suggested cover image: a Genos screenshot showing chat, a linked task, and a note.
- Verify the current demo, free-plan, browser-only, and roadmap statements before publishing.

---

A task can tell me what to do and still leave me unable to do it confidently.

The title may be clear. The assignee may be correct. The deadline may be visible. But the reason behind the task is often somewhere else.

Perhaps the decision was made in a chat thread. The supporting design lives in a note. A later message changed one requirement. Another task must finish first, but that dependency is only mentioned in a comment.

So I start searching.

I open the chat app and try the words I remember. I find the conversation, but it links to a document. I open the document and wonder whether it is still current. I return to the task and read the comments. Eventually, I reconstruct enough of the history to continue.

The information was not deleted.

It was all there.

What was missing was the path connecting it.

That repeated experience is why I started building **Genos**.

## I was doing archaeology instead of moving the work forward

Modern work is divided across specialized tools for good reasons.

Chat is good for fast discussion. Notes and documents are good for structured knowledge. Task trackers are good for ownership, priority, and status. I do not think those categories are wrong.

The problem is that real work does not respect their boundaries.

An idea begins in a conversation. The team agrees to act on it, so someone creates a task. Research or design work becomes a note. A dependency appears. The original assumption changes in another conversation. A few days later, someone asks for an update.

One piece of work has crossed several systems, but each system remembers only its own part.

The chat remembers what people said.

The task remembers what someone is expected to do.

The note remembers what was written down.

None of them necessarily remembers why one produced the next.

That creates a hidden category of work: context reconstruction.

It is the time spent asking questions such as:

- Where was this decided?
- Why does this task exist?
- Which document is current?
- What changed after this note was written?
- Which unfinished task is actually blocking this one?

The cost is not only the number of tabs we open. It is the uncertainty we carry after opening them.

## Copying information does not preserve the flow of work

The normal workaround is to copy and paste.

Create a task from a conversation, then copy a summary into the task description. Paste a document link into a comment. Add a link back to the chat if you remember. Update the document when the plan changes. Repeat the same status in another channel before the next meeting.

This works for a while. It also creates several versions of the same reality.

The task description may describe the original decision. The chat may contain a later exception. The note may explain the design but not the new constraint. The status update may be accurate today and misleading tomorrow.

More importantly, a copied sentence does not always preserve its role in the story.

A message can be a proposal, a decision, a reversal, a question, or a temporary workaround. Once it is copied somewhere else, that relationship is easy to lose.

I realized that I did not merely want a faster way to move text between tools. I wanted the transition itself to remain visible.

When a conversation becomes a task, I want the task to remember the conversation.

When a task produces a note, I want the note and the task to remain connected.

When one task blocks another, I want that dependency to exist as data rather than as a sentence someone must rediscover.

## AI search helps, but it cannot recover a link that was never stored

AI makes this problem look easier than it is.

An assistant can search across messages, notes, and tasks. It can summarize a long thread. It can retrieve several relevant passages and produce a fluent answer.

Those capabilities are useful. I wanted them in Genos too.

But retrieval is not the same as understanding how work changed.

Suppose a task was created because of one particular discussion. If the software never stored that relationship, an AI can only infer it from wording, timestamps, and similarity. It may find the right conversation. It may also find an older discussion that uses the same terms.

Both results can be relevant. Only one may explain the task.

A better model can make a better guess, but it cannot turn an unrecorded relationship into a fact.

That changed how I thought about workplace AI.

Before asking an AI to understand the whole project, the product must give it something reliable to understand. The connections between work objects need to be captured when the work crosses a boundary, not reconstructed months later from scattered prose.

## What I wanted Genos to do differently

Genos is a workspace that brings chat, tasks, milestones, and collaborative notes into one connected flow.

The goal is not simply to put many features behind one login. An all-in-one product can still be fragmented internally. A message and a task can live in the same database while knowing nothing about each other.

The goal is to preserve the path.

### A task can remain connected to the conversation that created it

When a discussion turns into work, the resulting task or milestone should not become an isolated card.

Someone opening the task later should be able to return to the original thread and see the discussion that produced it. That matters to the person doing the work, to someone reviewing it, and to a teammate who joins later.

It also reduces the pressure to rewrite the entire conversation into a perfect task description before anyone can proceed.

### A note can be created from a task without becoming another loose URL

Many tasks produce knowledge: research, decisions, specifications, meeting notes, runbooks, or implementation details.

Genos lets notes remain attached to the work they support. Instead of copying and pasting links between pages, the relationship can be part of the workspace itself.

A link tells you where something is. A relationship also tells you why it belongs there.

### Dependencies can be seen as a network, not only a list

Flat task lists are useful for sorting by status, owner, or date. They are less useful when the important question is, “What is blocking what?”

Genos can represent task and milestone dependencies as a graph so that users can see the shape of the work rather than reading every task one by one.

I also wanted this part to feel more engaging. Task management is often treated as administrative maintenance. A visual network makes planning feel closer to understanding a system than filling in a spreadsheet.

### Spotlight can become the front door to the workspace

I do not want users to remember which module contains the thing they need before they are allowed to search for it.

With Genos Spotlight, they can search across the workspace from one place. The ideal experience is simple: open Spotlight, describe or type what you need, and move directly to the relevant chat, task, milestone, or note.

Fewer app switches are helpful. More important is having one reliable starting point when you do not yet know where the answer lives.

### The AI should be a work buddy with evidence, not an oracle

Genos AI can answer questions across chat, tasks, and notes, summarize longer content, and return links to the sources it used.

That last part matters to me.

I do not want the product to hide uncertainty behind a confident paragraph. When an answer affects real work, the user should be able to inspect the underlying message, task, or note.

My longer-term goal is for Genos to feel like a useful work buddy: something that helps you find, understand, and eventually move work forward. It is not there yet, and the AI still needs significant improvement. I would rather state that clearly than present an unfinished assistant as magic.

## The page I want people to open first in the morning

There is another important part of the vision that is still under development: a useful project dashboard.

Teams repeatedly need to share the same basic information. What changed? What is in progress? What is blocked? What should I focus on today? Does anyone need help?

Today, answering those questions often means collecting updates from several tasks, comments, messages, and meetings.

I want the Genos dashboard to make that status visible without requiring everyone to reconstruct it manually. It should become the first page someone wants to open in the morning—not because the product demands attention, but because it quickly explains where attention is needed.

This is roadmap work, not a finished capability. I include it because it reflects the product I am trying to build: not a warehouse of work artifacts, but a place that helps a team understand the current state of its work.

## Who I am building it for

Genos is for people who recognize moments like these:

- You found the task but could not find the reason behind it.
- You rewrote the same context in chat, a note, and a task.
- You opened a linked document and could not tell whether it was still current.
- You explained a project's history again because a new teammate could not trace it.
- You had a complete task list but still could not see the real blocker.
- You asked an AI a workplace question and received an answer that sounded right but was difficult to verify.

I am one of those people. I built Genos because I wanted a better way to keep the “why” attached to the “what.”

It is still solo-built and early. It currently runs in the browser. The AI has limitations, and parts of the larger vision—especially the project dashboard and broader assistance—are still being built.

This is not a story about a finished product that has solved knowledge work.

It is an invitation to people who feel the same pain.

There is a no-login demo at **[genosai.dev](https://genosai.dev)**, and the free plan does not require a credit card.

If you try it, I would especially like to know where you expect work to remain connected—and where you believe separate tools are still the better choice.

Genos began with a simple frustration: the information was present, but the explanation had disappeared.

I am building it so that the next person, including my future self, can follow the path instead of starting the archaeology again.
