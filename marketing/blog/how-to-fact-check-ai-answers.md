# How to fact-check an AI answer about your own work

## Article body

```flow
Ask for a quote and a source per claim
Check the quote is really there
Check it is still current
Ask what was not read
```

You ask an assistant why the launch moved. It answers in three clear sentences. Now you have to tell a customer. Is it true?

An answer about your own work cannot be checked on the open web. It can be checked against your own messages and documents, if the answer points at them.

## 1. Ask for evidence you can check

"Cite your sources" gives you a list at the bottom, and you still have to search it. Ask for this instead:

```text
For each claim give:
- the claim
- one exact quote that supports it
- where the quote is from, and its date
If you have no quote for a claim,
write "no source" next to it.
```

## 2. Check that the quote exists

A made-up quote is the easiest error to catch, so let a program catch it:

```python
import re
import unicodedata

sources = {
    "launch-thread": "Priya: we move the launch to May 12. Auth is not done yet.",
    "release-note": "The launch date is May 5. QA starts one week before.",
}

answer = [
    ("launch-thread", "we move the launch to May 12"),
    ("release-note", "QA starts two weeks before"),
    ("budget-note", "the budget is approved"),
]

def plain(text):
    text = unicodedata.normalize("NFKC", text).lower()
    return re.sub(r"\s+", " ", text).strip()

for source_id, quote in answer:
    if source_id not in sources:
        verdict = "NO SUCH SOURCE"
    elif len(plain(quote).split()) < 3:
        verdict = "TOO SHORT"
    elif plain(quote) in plain(sources[source_id]):
        verdict = "found"
    else:
        verdict = "NOT IN THE SOURCE"
    print(f"{verdict:17} [{source_id}] {quote}")
```

It prints:

```text
found             [launch-thread] we move the launch to May 12
NOT IN THE SOURCE [release-note] QA starts two weeks before
NO SUCH SOURCE    [budget-note] the budget is approved
```

A quote of one or two words matches almost any text, so the program refuses it.

## 3. Read the ones that matter

"Found" means the words are there. It does not mean they support the claim. Open the source for the claim you are about to act on and read the lines around the quote. "We could move it to May 12" is not a decision.

## 4. Check the date

An old plan is quoted just as confidently as a new one. Look for a later message that changes it. Ask: "Is there anything newer on this than the sources you used?"

## 5. Ask what was not read

The assistant saw only what it searched and what it may open. Ask it to list where it looked. A private channel, a meeting or a hallway talk is not in there.

## If you keep the answer

A saved answer is useful next week, with two rules. Show it only to people who can open **all** of its sources, because the text itself can quote them. And do not let it count as evidence later: a summary that cites a summary drifts away from what was said.

*[Genos](https://genosai.dev) is a workspace for chat, tasks and notes. Its own AI puts [links to the sources](/blog/ai-answers-need-receipts) on its answers, which makes step 3 one click. A link does not make an answer right. Drafted with AI assistance; the program was run before publishing.*
