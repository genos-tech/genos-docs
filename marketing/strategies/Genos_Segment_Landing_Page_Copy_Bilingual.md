# Genos Segment Landing Page Copy — Japanese / English

**Version:** 2026-08-15  
**Purpose:** Target-specific landing-page copy for Genos  
**Target routes:** Research, general knowledge-work teams, project/startup teams, and students  
**Implementation target:** Reuse the structure and visual components of the current `LandingPage.tsx`, while replacing generic product copy with segment-specific outcomes, examples, proof, and calls to action.

---

## 0. Executive recommendation

Genos should not use one landing page to explain the product to every possible user.

The product has one shared thesis:

> **Genos keeps discussions, notes, tasks, plans, and results connected so people and AI can follow how work happened and decide what should happen next.**

However, each target experiences that value through a different work loop:

| Route | Primary work loop | Main conversion goal |
|---|---|---|
| `/for-research` | Question → experiment → result → conclusion → next experiment | Research pilot or individual signup |
| `/for-teams` | Meeting → decision → task → result → follow-up | Four-week team pilot |
| `/for-projects` | Discussion → decision → specification → task → release | Team signup or project pilot |
| `/for-students` | Lecture → note → assignment → feedback → next study plan | Free activation and invitation |

The generic homepage should explain the common category and route visitors to the page that matches their work. Each segment page should then use the vocabulary, examples, screenshots, objections, and CTA that belong to that audience.

### Recommended generic category

**Japanese**

> 仕事・研究・学習の経緯をつなぐAIワークスペース

**English**

> An AI workspace that keeps the history of work, research, and learning connected.

### Recommended generic brand line

**Japanese**

> 仕事には、経緯がある。Genosは、そのつながりを残す。

**English**

> Your work has a history. Genos keeps it connected.

---

## 1. Product-truth guardrails for every landing page

The segment pages should sell the strongest current value without presenting roadmap items as available today.

### 1.1 Claims that are safe to use now

- Genos is a browser-based workspace with chat, notes, tasks, todos, projects, and calendar-related workflows.
- Genos AI can answer across workspace information and return links to supporting sources.
- Genos can summarize long notes and chat threads.
- Genos can read information about tasks, dependencies, blockers, projects, milestones, sprints, team activity, schedules, and selected GitHub pull-request data.
- On plans with agent actions enabled, Genos can propose changes to tasks, notes, todos, and calendar events.
- Every agent write waits for the user’s approval.
- Genos can create a structured task plan, including a milestone, task tree, and dependencies, through an approval flow.
- The interface and AI answer language support Japanese and other available UI languages.
- A no-login demo and a free plan without a credit card are available.
- The current product is web-browser only.

### 1.2 Claims not to make yet

Do not say or imply that Genos currently:

- imports or continuously synchronizes all Slack, Notion, Jira, Google Drive, or external-tool history;
- can accept a PDF or image directly inside an AI question;
- can search every attachment stored in the workspace;
- can remind a user later, run a custom recurring brief, or trigger an action when an event occurs;
- can send or reply to chat messages, react, pin, or mark channels read;
- can independently create and manage every project, folder, milestone, sprint, custom field, or dependency;
- can edit a proposed action before approval or undo every approved action;
- acts autonomously without user approval;
- automatically reconstructs every missing relationship in a project;
- “understands everything” about a person or team.

### 1.3 Recommended wording changes from the current generic page

Avoid a headline such as:

> Slack・Notion・Jiraを、ひとつのワークスペースに。

unless the product truly performs the integration or migration implied by that sentence. A safer shared expression is:

> 会話・ノート・タスクを、最初からつながったひとつのワークスペースに。

Likewise, prefer:

> AI that answers from connected work, with links to its sources.

rather than:

> AI that understands everything about your work.

The first is specific, demonstrable, and trustworthy. The second creates expectations beyond the verified current scope.

---

## 2. Shared page architecture

The four pages should reuse one component structure and vary the content configuration.

1. `hero`
2. `socialProof`
3. `problem`
4. `workflow` — recommended new section
5. `solution`
6. `features`
7. `context`
8. `ai`
9. `approvalTrust` — recommended new section
10. `currentAndNext` — recommended new section
11. `audience`
12. `comparison`
13. `cta`
14. `faq`
15. `footer`

### Shared trust strip

**Japanese**

- 回答には、元の情報へ戻れるリンク
- AIによる書き込みは、実行前に必ず確認
- ログイン不要のデモ・クレジットカード不要

**English**

- Answers link back to their sources
- AI writes only after you approve
- No-login demo and no credit card required

### Shared availability labels

Use these labels consistently:

**Japanese**

- `現在利用できます`
- `ロードマップ — 現在は未提供`

**English**

- `Available now`
- `On the roadmap — not available today`

Do not use “coming soon” unless there is a committed release date.

---

# 3. Landing page: Genos for Research

## 3.1 Page strategy

| Item | Recommendation |
|---|---|
| Route | `/for-research` |
| Primary audience | PhD students, postdocs, research assistants, independent researchers, small labs, R&D teams |
| Core job | Preserve what was tried, what happened, what was learned, and why the next step was selected |
| Primary CTA | Try the demo |
| Secondary CTA | Discuss a four-week research pilot |
| Best first proof | One research theme managed for four weeks |
| Tone | Precise, evidence-oriented, calm, transparent |
| Avoid | “AI scientist,” automatic scientific conclusions, paper/PDF ingestion claims, regulated-ELN claims |

## 3.2 SEO and social metadata

### Japanese

- **Page title:** `Genos for Research | 実験・結果・次の判断をつなぐAIワークスペース`
- **Meta description:** `実験ノート、タスク、予定、結果をひとつの研究履歴として管理。Genos AIが根拠リンク付きで過去の経緯を整理し、次の実験に必要な行動計画づくりを支援します。`
- **OG title:** `研究の記録を、次の判断につなげる。`
- **OG description:** `何を試し、何が起き、何を学び、次に何をするのか。研究の流れを、ノート・タスク・予定・AIでつなぎます。`

### English

- **Page title:** `Genos for Research | Connect experiments, results, and next decisions`
- **Meta description:** `Keep research notes, tasks, schedules, results, and decisions in one connected history. Ask Genos what changed, what was learned, and what needs to happen next—with links to the source.`
- **OG title:** `Turn research records into the next decision.`
- **OG description:** `Keep what you tried, what happened, what you learned, and what comes next connected in one research workspace.`

## 3.3 `hero`

### Japanese

- **Badge:** `研究者・小規模研究チーム向け · MVP公開中`
- **Title:** `研究の記録を、次の判断につなげる。`
- **Title sub:** `実験ノート・タスク・予定・結果を、ひとつの研究履歴に。`
- **Lead:** `研究では、結果だけでなく「なぜその方法を試したのか」「何が次の方針を変えたのか」が重要です。Genosは、研究ノート、タスク、予定、議論をひとつのワークスペースに置き、Genos AIが根拠へのリンク付きで経緯をたどれるようにします。次の実験に必要なタスクや予定を提案させる場合も、実行前にあなたが内容を確認します。`
- **Primary CTA:** `デモを試す`
- **Secondary CTA:** `研究パイロットを相談する`
- **Footnote:** `ログインなしで体験できます。無料プランはクレジットカード不要です。現在はWebブラウザのみで利用できます。`

### English

- **Badge:** `For researchers and small labs · MVP live`
- **Title:** `Turn research records into the next decision.`
- **Title sub:** `Keep experiments, notes, tasks, schedules, and results in one connected history.`
- **Lead:** `Research depends on more than the final result. You also need to remember why a method was chosen, what changed the interpretation, and what should happen next. Genos keeps research notes, tasks, schedules, and discussions in one workspace, then lets you ask across that history with links to the source. When Genos proposes tasks or calendar changes, you review them before anything is written.`
- **Primary CTA:** `Try the demo`
- **Secondary CTA:** `Discuss a research pilot`
- **Footnote:** `Explore without logging in. The free plan requires no credit card. Genos is currently available in a web browser.`

## 3.4 `socialProof`

### Japanese

1. `実験・結果・次の行動を、ひとつの流れとして保存`
2. `AIの回答から、元のノートやタスクへ戻れる`
3. `タスクや予定の作成は、必ず確認してから実行`

### English

1. `Keep experiments, results, and next actions connected`
2. `Open the notes and tasks behind every AI answer`
3. `Review every proposed task or calendar change before it runs`

## 3.5 `problem`

### Japanese

- **Eyebrow:** `The research gap`
- **Title:** `結果は残る。判断の経緯が消えていく。`
- **Body:** `実験結果はノートに残り、作業はタスクに入り、次回の予定はカレンダーに入る。それでも数週間後には、なぜ条件を変えたのか、どの観察が次の仮説につながったのかを、もう一度探し直すことになります。`
- **Questions:**
  - `なぜ、方法Aを使うのをやめたのか？`
  - `どの結果が、次の実験条件を変えたのか？`
  - `まだ確認できていない前提は何か？`
  - `次回の研究レビューまでに、何を準備すべきか？`
- **Closing:** `研究の価値は、個々の記録だけではなく、その間にある「だから次にこれをする」というつながりにもあります。`

#### Problem cards

1. **実験が理由から離れる**  
   手順と結果は残っていても、なぜその条件を選んだのかが別の会話や個人の記憶に残る。
2. **結果が次の判断につながらない**  
   観察、解釈、結論、次の行動が別々に管理され、研究レビューのたびに再構成が必要になる。
3. **チームの記憶が人に依存する**  
   新しいメンバーが過去の判断を理解するために、同じ質問と調査を繰り返す。

### English

- **Eyebrow:** `The research gap`
- **Title:** `The result survives. The reasoning around it fades.`
- **Body:** `Results live in notes, work lives in task lists, and the next run lives on a calendar. A few weeks later, the team still has to reconstruct why a condition changed or which observation led to the next hypothesis.`
- **Questions:**
  - `Why did we stop using method A?`
  - `Which result changed the next experimental condition?`
  - `What assumptions are still unresolved?`
  - `What should we prepare before the next research review?`
- **Closing:** `The value of a research record is not only what it contains. It is also the path from evidence to the next decision.`

#### Problem cards

1. **Experiments lose their rationale**  
   The protocol and result remain, but the reason for choosing a condition stays in a conversation or in someone’s memory.
2. **Results do not lead cleanly to the next step**  
   Observation, interpretation, conclusion, and action are stored separately and must be reconstructed at every review.
3. **Research memory depends on people**  
   New members repeat old questions because the path behind earlier decisions is hard to follow.

## 3.6 `workflow`

### Japanese

- **Eyebrow:** `A connected research loop`
- **Title:** `問いから次の実験まで、経緯を切らさない。`
- **Body:** `Genosでは、研究の各段階を別々の記録として保存しながら、同じテーマ・プロジェクトの流れとしてたどれます。`

```text
研究の問い
  ↓
仮説
  ↓
実験・調査
  ↓
観察・結果
  ↓
考察・結論
  ↓
次の実験計画
```

### English

- **Eyebrow:** `A connected research loop`
- **Title:** `Keep the path from question to next experiment intact.`
- **Body:** `Genos lets each stage remain a distinct record while keeping it traceable as part of the same research theme or project.`

```text
Research question
  ↓
Hypothesis
  ↓
Experiment or investigation
  ↓
Observation and result
  ↓
Interpretation and conclusion
  ↓
Next experiment plan
```

## 3.7 `solution`

### Japanese

- **Eyebrow:** `A better research record`
- **Title:** `研究ログを保存するだけでなく、次の判断に使える形でつなぐ。`
- **Body:** `Genosは、ノート、タスク、Todo、予定、議論を同じ研究ワークスペースに置きます。Genos AIは、その中に保存された情報を横断して回答し、根拠になった場所へのリンクを返します。AIに記録や計画の作成を依頼した場合は、提案内容を確認してから実行できます。`

### English

- **Eyebrow:** `A better research record`
- **Title:** `Do more than store research. Keep it usable for the next decision.`
- **Body:** `Genos brings notes, tasks, todos, schedules, and discussions into the same research workspace. Genos AI answers across the information stored there and links back to the supporting records. When you ask it to create or update work, the proposal waits for your approval.`

## 3.8 `features`

### Feature 1 — Research Notes / 研究ノート

**Japanese subtitle:** `手順・観察・考察を、実際の作業につなげる`  
**Japanese bullets:**

- `実験メモ、週次レビュー、考察、決定を共同ノートに保存`
- `関連するタスクや議論と同じワークスペースで管理`
- `長いノートを要約し、内容について続けて質問`

**English subtitle:** `Connect protocols, observations, and conclusions to the work around them`  
**English bullets:**

- `Keep experiment notes, weekly reviews, interpretations, and decisions in collaborative notes`
- `Manage the related tasks and discussions in the same workspace`
- `Summarize a long note and ask follow-up questions about it`

### Feature 2 — Plans and Actions / 計画と行動

**Japanese subtitle:** `次の実験を、タスクと予定に落とし込む`  
**Japanese bullets:**

- `研究テーマごとのタスク、Todo、期限、予定を管理`
- `ノートの内容から、次の作業計画をGenosに提案させる`
- `AIによる作成・更新は、実行前に内容を確認`

**English subtitle:** `Turn the next experiment into tasks and scheduled work`  
**English bullets:**

- `Manage tasks, todos, deadlines, and calendar events for a research theme`
- `Ask Genos to propose the next work plan from the notes already in the workspace`
- `Review every AI-created or updated item before it is written`

### Feature 3 — Source-linked AI / 根拠へ戻れるAI

**Japanese subtitle:** `過去を探し直さず、答えの根拠を確認する`  
**Japanese bullets:**

- `研究ノート、タスク、予定、議論を横断して質問`
- `回答から元の情報へ戻れるクリック可能なリンク`
- `プロジェクト、マイルストーン、進捗、ブロッカーも確認`

**English subtitle:** `Ask across the history and inspect the evidence behind the answer`  
**English bullets:**

- `Ask across research notes, tasks, schedules, and discussions`
- `Follow clickable links back to the original records`
- `Check project, milestone, progress, and blocker information`

## 3.9 `context`

### Japanese

- **Eyebrow:** `Evidence before confidence`
- **Title:** `検索結果を並べるだけでなく、どの記録が答えを支えているかを示す。`
- **Body:** `「同じ単語が含まれている記録」と「次の判断を変えた記録」は同じではありません。Genosは、ワークスペースに保存されたノート、タスク、議論、予定を使って回答し、元の記録へのリンクを返します。AIの要約だけで判断せず、自分で根拠を確認できます。`
- **Points:**
  - `研究テーマに関係する複数の記録を横断`
  - `回答に使ったノートやタスクへ戻れる`
  - `未完了作業、ブロッカー、期限を研究履歴と一緒に確認`
  - `新しいメンバーも、結論だけでなく経緯を追える`

### English

- **Eyebrow:** `Evidence before confidence`
- **Title:** `Do not stop at a plausible summary. See which records support it.`
- **Body:** `A record that shares the same words is not always the record that changed the next decision. Genos answers from the notes, tasks, discussions, and schedules stored in the workspace, then links back to the originals. You can inspect the evidence instead of trusting a summary in isolation.`
- **Points:**
  - `Ask across multiple records related to the same research theme`
  - `Open the notes and tasks used in an answer`
  - `Review open work, blockers, and deadlines alongside the research history`
  - `Help new members follow the path, not only the conclusion`

## 3.10 `ai`

### Japanese

- **Eyebrow:** `Genos AI for research`
- **Title:** `何を試し、何を学び、次に何をするのかを質問できる。`
- **Body:** `Genos AIは、ワークスペースに保存された研究ノート、タスク、予定、議論を読み、普段の言葉で答えます。回答には元の記録へのリンクが付きます。計画の作成を依頼した場合は、提案を確認してからタスクや予定へ反映できます。`
- **Agent tagline:** `Ask. Trace. Plan.`
- **Example prompts:**
  - `先週、何を試して、何が分かりましたか？`
  - `どの結果が、次の実験方針を変えましたか？`
  - `次回の実験前に、まだ確認が必要なことは何ですか？`
  - `この研究ノートをもとに、次の作業計画を提案してください。`
  - `金曜日の研究レビュー前に確認すべきタスクと予定をまとめてください。`

### English

- **Eyebrow:** `Genos AI for research`
- **Title:** `Ask what was tried, what was learned, and what needs to happen next.`
- **Body:** `Genos AI reads the research notes, tasks, schedules, and discussions stored in the workspace and answers in plain language with links to the original records. When you ask it to create a plan, you can review the proposal before it becomes tasks or calendar events.`
- **Agent tagline:** `Ask. Trace. Plan.`
- **Example prompts:**
  - `What did we try last week, and what did we learn?`
  - `Which result caused us to change the next experiment?`
  - `What is still unresolved before the next run?`
  - `Propose a task plan for the next experiment from these notes.`
  - `What should I review before Friday’s research meeting?`

## 3.11 `approvalTrust`

### Japanese

- **Eyebrow:** `Human approval by design`
- **Title:** `AIが勝手に研究記録や計画を書き換えることはありません。`
- **Body:** `Genosがタスク、ノート、Todo、予定の作成や更新を提案すると、実行前に確認画面で内容を表示します。研究者が承認するまで、変更は行われません。`
- **Three steps:** `依頼する` → `提案を確認する` → `承認して実行する`

### English

- **Eyebrow:** `Human approval by design`
- **Title:** `Genos does not silently rewrite your research records or plans.`
- **Body:** `When Genos proposes creating or updating a task, note, todo, or calendar event, it shows the proposed change first. Nothing is written until a person approves it.`
- **Three steps:** `Ask` → `Review the proposal` → `Approve the change`

## 3.12 `currentAndNext`

### Japanese

#### 現在利用できます

- 研究ノート、タスク、Todo、予定を同じワークスペースで管理
- ノート・タスク・議論等を横断したAI回答と出典リンク
- 長いノートやスレッドの要約
- プロジェクト、マイルストーン、スプリント、ブロッカー等の確認
- タスク計画、ノート、Todo、予定の承認付き作成・更新
- GitHub pull requestに関する読み取り

#### ロードマップ — 現在は未提供

- AIへの質問にPDFや画像を直接添付
- すべての添付資料を横断する検索
- リマインダー、定期研究ブリーフ、イベント通知
- AIによるProject / Folder等のより深い整理
- 過去の特定時点を再現するtime-travel表示

### English

#### Available now

- Manage research notes, tasks, todos, and schedules in the same workspace
- Ask across notes, tasks, discussions, and related records with source links
- Summarize long notes and threads
- Review projects, milestones, sprints, blockers, and related work
- Create or update task plans, notes, todos, and calendar events through approval
- Read selected GitHub pull-request information

#### On the roadmap — not available today

- Attach a PDF or image directly to an AI question
- Search across every attachment in the workspace
- Reminders, recurring research briefs, and event-triggered alerts
- Deeper AI organization of projects, folders, and related structures
- Time-travel views of past workspace state

## 3.13 `audience`

### Japanese

- **Eyebrow:** `Who it is for`
- **Title:** `研究の経緯を、個人の記憶だけに置きたくない人へ。`
- **Items:**
  - `複数の実験や調査を並行しているPhD学生・Postdoc`
  - `週次レビューで結果と次の作業を整理する小規模研究室`
  - `研究ノートとタスク管理が別々になっている研究チーム`
  - `過去の判断理由を新メンバーへ説明することが多いR&Dチーム`
  - `一人で研究を進め、過去の自分の判断を追いたい独立研究者`
- **Hook quote:** `なぜ、この条件に変えたんだっけ？`
- **Hook line:** `その答えを人の記憶ではなく、研究の記録からたどりたいなら、Genosを試す価値があります。`

### English

- **Eyebrow:** `Who it is for`
- **Title:** `For researchers who do not want the history of a project to live only in someone’s memory.`
- **Items:**
  - `PhD students and postdocs running several experiments or investigations`
  - `Small labs that review results and next actions every week`
  - `Research teams whose notes and task management live in separate places`
  - `R&D teams that repeatedly explain earlier decisions to new members`
  - `Independent researchers who need to follow the reasoning of their past self`
- **Hook quote:** `Why did we change this condition again?`
- **Hook line:** `If the answer should be traceable from the research record instead of someone’s memory, Genos is worth testing.`

### Scope note

Genos should not be positioned as a regulated ELN, LIMS, instrument-data repository, or compliance system at the MVP stage. Position it as a connected research-planning and research-memory workspace.

## 3.14 `comparison`

### Japanese

| 項目 | 分散した研究フロー | Genos |
|---|---|---|
| 実験ノート | 結果だけが残り、関連タスクと離れる | ノートを実際の作業と同じワークスペースに保存 |
| 次の行動 | 会議後に別のTodoやカレンダーへ転記 | AIが計画を提案し、確認後にタスクや予定へ反映 |
| 過去の確認 | ファイル、メッセージ、タスクを個別に検索 | ワークスペースを横断して質問し、出典を開く |
| チーム引き継ぎ | 結論だけ共有され、判断理由が抜ける | 結論と関連記録を一緒にたどる |
| AI | もっともらしい要約だけを受け取る | 元の記録へのリンク付きで回答を確認 |

### English

| Area | Scattered research workflow | Genos |
|---|---|---|
| Experiment notes | The result survives, disconnected from the work around it | Notes stay in the same workspace as the related work |
| Next actions | Someone copies decisions into a separate task list or calendar | Genos proposes a plan and writes it only after approval |
| Looking back | Search files, messages, and tasks one by one | Ask across the workspace and open the supporting records |
| Handover | The conclusion transfers but the rationale is lost | Follow the conclusion together with its related history |
| AI | Receive a plausible summary in isolation | Verify the answer through links to the original records |

## 3.15 `cta`

### Japanese

- **Title:** `研究室全体を移行する前に、ひとつの研究テーマで試してください。`
- **Body:** `最初のパイロットは、一つの研究テーマを4週間Genosで運用するだけで十分です。研究ノート、関連タスク、予定、週次レビューをつなぎ、過去を探す時間が減るか、次の判断が明確になるかを確認します。`
- **Primary CTA:** `デモを試す`
- **Secondary CTA:** `4週間の研究パイロットを相談する`

### English

- **Title:** `Test one research theme before moving an entire lab.`
- **Body:** `A first pilot can be as small as one research theme for four weeks. Keep the notes, related tasks, schedules, and weekly reviews connected, then measure whether the team spends less time reconstructing the past and makes the next decision more clearly.`
- **Primary CTA:** `Try the demo`
- **Secondary CTA:** `Discuss a four-week research pilot`

## 3.16 `faq`

### Japanese

1. **GenosはPDFや論文を直接読めますか？**  
   現在、AIへの質問にPDFや画像を直接添付する機能と、ワークスペース内の全添付を横断検索する機能は未提供です。現時点では、Genos内のノート、タスク、議論、予定などを中心に質問できます。ファイルを質問へ添付する機能はロードマップに含まれています。

2. **電子実験ノートやLIMSの代わりになりますか？**  
   現在のGenosは、研究の記録・計画・タスク・予定・振り返りをつなぐワークスペースです。規制対応、機器データ管理、正式なELN / LIMS要件を満たす製品としては提供していません。

3. **AIが研究記録を自動で変更しますか？**  
   いいえ。AIによるタスク、ノート、Todo、予定の作成・更新は、実行前に確認を求めます。承認されるまで変更されません。

4. **一人でも使えますか？**  
   はい。個人研究者や大学院生は、自分の研究ノート、タスク、予定をつなぐ個人ワークスペースとして利用できます。小規模チームでは共同ノートやプロジェクト履歴として使えます。

5. **AIの答えを信用してよいですか？**  
   AIの回答には誤りが含まれる可能性があります。Genosは回答に使った元の情報へのリンクを返すため、重要な判断では必ず根拠を開いて確認してください。

### English

1. **Can Genos read a PDF or paper directly?**  
   Not yet through the AI question flow. Direct PDF or image attachment to an ask, and search across every workspace attachment, are roadmap items. Today, Genos answers mainly from notes, tasks, discussions, schedules, and other supported workspace records.

2. **Does Genos replace an ELN or LIMS?**  
   Genos currently connects research records, plans, tasks, schedules, and reviews. It is not positioned as a regulated ELN, LIMS, or instrument-data system.

3. **Can the AI change research records automatically?**  
   No. AI-created or updated tasks, notes, todos, and calendar events wait for human approval before anything is written.

4. **Can an individual researcher use it?**  
   Yes. An independent researcher or graduate student can use Genos as a personal workspace for connected notes, tasks, and schedules. Small teams can use shared notes and project history.

5. **Should I trust every AI answer?**  
   AI can be wrong. Genos links answers back to the records it used so you can inspect the evidence before making an important research decision.

## 3.17 Screenshot plan

Use real product screenshots only.

1. Hero: workspace showing one research project with a note, task list, and calendar context.
2. Feature 1: research note with observations and links to related tasks.
3. Feature 2: proposed task plan or approval card.
4. Feature 3: Genos AI answer with visible source links.
5. Do not show a PDF upload, reminder, automatic experiment design, or timeline view until those capabilities ship.

## 3.18 Headline tests

### Japanese alternatives

- `何を試し、何を学び、次に何をするのか。すべてをつなぐ研究ワークスペース。`
- `研究ノートを、保存場所から意思決定の履歴へ。`

### English alternatives

- `Keep what you tried, what you learned, and what comes next connected.`
- `Turn your research log into a history of decisions.`

---

# 4. Landing page: Genos for General Knowledge-Work Teams

## 4.1 Page strategy

| Item | Recommendation |
|---|---|
| Route | `/for-teams` |
| Primary audience | Operations, sales, marketing, recruiting, customer service, education, NPOs, professional services, and small-business management teams |
| Core job | Keep meeting decisions, owners, deadlines, results, and follow-ups connected |
| Primary CTA | Start with the demo |
| Secondary CTA | Discuss a four-week workflow pilot |
| Best first proof | One recurring weekly workflow used by three to eight people |
| Tone | Plain, practical, low-jargon, trustworthy |
| Avoid | Developer language, graph terminology, “AI transformation,” autonomous-agent promises |

## 4.2 SEO and social metadata

### Japanese

- **Page title:** `Genos for Teams | 会議・ノート・タスクをつなぐAIワークスペース`
- **Meta description:** `会議で決まったことをノート、担当、期限、進捗へつなげる。Genos AIが業務の状況を根拠リンク付きで整理し、タスクや予定は確認後に作成します。`
- **OG title:** `会議で決まったことを、次の会議まで消さない。`
- **OG description:** `ノート・担当・期限・進捗を、ひとつの業務フローに。AIに詳しくなくても使える、承認付きのAIワークスペース。`

### English

- **Page title:** `Genos for Teams | Connect meetings, notes, tasks, and follow-ups`
- **Meta description:** `Keep decisions, owners, deadlines, progress, and follow-ups in one connected workflow. Ask Genos what happened and approve any proposed task or calendar change before it runs.`
- **OG title:** `Make sure decisions survive the meeting.`
- **OG description:** `Keep notes, owners, deadlines, and follow-ups in one AI-ready workflow—without giving AI permission to act on its own.`

## 4.3 `hero`

### Japanese

- **Badge:** `小規模チーム向け · AIの専門知識は不要`
- **Title:** `会議で決まったことを、次の会議まで消さない。`
- **Title sub:** `ノート・担当・期限・進捗を、ひとつの業務フローに。`
- **Lead:** `会議では決まったのに、タスクになっていない。担当は決まったのに、期限が分からない。次の会議で、また同じ確認から始まる。Genosは、会議のノート、タスク、Todo、予定をひとつのワークスペースに置き、Genos AIが「何が決まり、何が残っているか」を根拠リンク付きで答えます。タスクや予定を作るときも、実行前に人が確認します。`
- **Primary CTA:** `デモを試す`
- **Secondary CTA:** `業務パイロットを相談する`
- **Footnote:** `ログインなしで体験できます。無料プランはクレジットカード不要です。現在はWebブラウザのみで利用できます。`

### English

- **Badge:** `For small teams · No AI expertise required`
- **Title:** `Make sure decisions survive the meeting.`
- **Title sub:** `Keep notes, owners, deadlines, progress, and follow-ups in one workflow.`
- **Lead:** `The meeting ended with a decision, but no task was created. Someone owns the follow-up, but the deadline is unclear. The next meeting begins by asking the same questions again. Genos keeps meeting notes, tasks, todos, and schedules in one workspace. Genos AI answers what was decided and what remains open, with links to the source—and no task or calendar change happens until a person approves it.`
- **Primary CTA:** `Try the demo`
- **Secondary CTA:** `Discuss a workflow pilot`
- **Footnote:** `Explore without logging in. The free plan requires no credit card. Genos is currently available in a web browser.`

## 4.4 `socialProof`

### Japanese

1. `会議 → ノート → タスク → 次回フォローをひとつに`
2. `普段の言葉で、未完了・期限・ブロッカーを確認`
3. `AIによる変更は、必ず承認してから実行`

### English

1. `Keep meetings, notes, tasks, and follow-ups together`
2. `Ask about open work, deadlines, and blockers in plain language`
3. `Approve every AI-proposed change before it runs`

## 4.5 `problem`

### Japanese

- **Eyebrow:** `The everyday operations gap`
- **Title:** `記録はあるのに、次に何をすべきかが見えない。`
- **Body:** `議事録はドキュメント、担当はチャット、期限はカレンダー、進捗は担当者の頭の中。情報は残っていても、業務としてつながっていなければ、確認と転記に時間がかかります。`
- **Questions:**
  - `前回の会議で、何が決まりましたか？`
  - `まだ終わっていないフォローは何ですか？`
  - `今週の業務を止めているものは何ですか？`
  - `誰が、いつまでに、何をする予定ですか？`
- **Closing:** `Genosが目指すのは「AIを導入した会社」になることではなく、毎週の仕事を少し明確にすることです。`

#### Problem cards

1. **議事録が保管庫になる**  
   会議の内容は残るが、担当・期限・次の確認につながらない。
2. **フォローが人に依存する**  
   誰かが覚えている限り進むが、その人が忙しいと業務が止まる。
3. **AIの使い道が抽象的なまま**  
   チャットAIはあるが、実際のノート、タスク、予定とつながっていない。

### English

- **Eyebrow:** `The everyday operations gap`
- **Title:** `The records exist, but the next action is still unclear.`
- **Body:** `The meeting note is in a document, the owner was named in chat, the deadline is on a calendar, and progress lives in someone’s head. The information may be preserved, but the workflow is not connected.`
- **Questions:**
  - `What did we decide in the last meeting?`
  - `Which follow-ups are still incomplete?`
  - `What is blocking this week’s work?`
  - `Who is doing what, and by when?`
- **Closing:** `The goal is not to become “an AI company.” It is to make the team’s recurring work clearer every week.`

#### Problem cards

1. **Meeting notes become storage**  
   The discussion is preserved but does not turn into an owner, deadline, or follow-up.
2. **Follow-up depends on memory**  
   Work progresses while one person remembers everything, then stalls when that person is busy.
3. **AI remains abstract**  
   The team has access to a chat assistant, but it is disconnected from the actual notes, tasks, and schedules.

## 4.6 `workflow`

### Japanese

- **Eyebrow:** `One recurring workflow`
- **Title:** `会社全体を変える前に、毎週繰り返す一つの業務をつなぐ。`
- **Body:** `営業会議、採用レビュー、顧客対応、マーケティング進捗、業務改善会議。まずは一つの定例業務をGenosで運用します。`

```text
会議・相談
  ↓
共有ノート・決定
  ↓
タスク・Todo・予定
  ↓
進捗とブロッカーの確認
  ↓
結果・次のフォロー
```

### English

- **Eyebrow:** `One recurring workflow`
- **Title:** `Connect one weekly process before changing the whole company.`
- **Body:** `A sales review, hiring review, client-delivery meeting, marketing check-in, or operations meeting is enough for the first pilot.`

```text
Meeting or discussion
  ↓
Shared note and decision
  ↓
Tasks, todos, and schedule
  ↓
Progress and blocker check
  ↓
Result and next follow-up
```

## 4.7 `solution`

### Japanese

- **Eyebrow:** `A practical way to use AI`
- **Title:** `会議の記録を、確認できる行動に変える。`
- **Body:** `Genosは、ノート、タスク、Todo、予定を同じ業務ワークスペースに置きます。Genos AIに「何が決まったか」「何が残っているか」を聞き、必要ならノートからタスク計画や予定を提案させます。提案は人が確認し、承認されたものだけが反映されます。`

### English

- **Eyebrow:** `A practical way to use AI`
- **Title:** `Turn meeting records into visible, reviewable action.`
- **Body:** `Genos keeps notes, tasks, todos, and schedules in the same workflow. Ask what was decided or what remains open, then have Genos propose a task plan or calendar change from the records already there. A person reviews every proposal before it is applied.`

## 4.8 `features`

### Feature 1 — Shared Decisions / 共有ノートと決定

**Japanese subtitle:** `会議の内容を、次の仕事から切り離さない`  
**Japanese bullets:**

- `議事録、決定事項、顧客情報、運用メモを共同ノートに保存`
- `関連するタスクや予定を同じワークスペースで管理`
- `長いノートやスレッドを要約して、必要な点だけ確認`

**English subtitle:** `Keep meeting records connected to the work they create`  
**English bullets:**

- `Store meeting notes, decisions, client records, and operating notes collaboratively`
- `Manage the related tasks and schedules in the same workspace`
- `Summarize long notes or threads and focus on what matters`

### Feature 2 — Approved Actions / 確認してから実行するAI

**Japanese subtitle:** `ノートから、担当・期限・予定を提案`  
**Japanese bullets:**

- `会議ノートからタスク計画を提案`
- `Todoやカレンダー予定の作成・更新を依頼`
- `AIの提案内容を確認し、承認したものだけを実行`

**English subtitle:** `Turn notes into owners, deadlines, and scheduled work`  
**English bullets:**

- `Ask Genos to propose a task plan from a meeting note`
- `Create or update todos and calendar events through the agent`
- `Review the proposal and run only the changes you approve`

### Feature 3 — Weekly Visibility / 毎週の状況確認

**Japanese subtitle:** `未完了・期限・負荷・ブロッカーを、質問するだけで確認`  
**Japanese bullets:**

- `チームのタスク、期限、ブロッカー、進捗を横断して質問`
- `担当者別の負荷や、自分の優先作業を確認`
- `回答から元のタスクやノートへ戻れる`

**English subtitle:** `Ask about open work, deadlines, workload, and blockers`  
**English bullets:**

- `Ask across team tasks, deadlines, blockers, and progress`
- `Review workload by person or the work that needs your attention`
- `Open the tasks and notes behind the answer`

## 4.9 `context`

### Japanese

- **Eyebrow:** `AI inside the workflow`
- **Title:** `AIの使い方を考えるのではなく、いつもの業務について質問する。`
- **Body:** `新しいAIツールを導入しても、何を聞けばよいか分からなければ使われません。Genosでは、会議ノート、タスク、Todo、予定が同じ場所にあるため、「前回何を決めたか」「誰の作業が止まっているか」と、普段の業務の言葉で質問できます。`
- **Points:**
  - `専門的なプロンプトではなく、日常の質問で使える`
  - `回答の根拠になったノートやタスクを開ける`
  - `AIの提案は、実行前に人が確認`
  - `まず一つの業務から始められる`

### English

- **Eyebrow:** `AI inside the workflow`
- **Title:** `Do not invent an AI use case. Ask about the work your team already does.`
- **Body:** `A new AI tool will not be adopted if people do not know what to ask. In Genos, meeting notes, tasks, todos, and schedules already live together, so the team can ask ordinary questions such as what was decided or whose work is blocked.`
- **Points:**
  - `Use everyday questions instead of specialized prompting`
  - `Open the notes and tasks behind an answer`
  - `Keep a person in control of every proposed change`
  - `Start with one workflow instead of replacing the whole stack`

## 4.10 `ai`

### Japanese

- **Eyebrow:** `Genos AI for teams`
- **Title:** `チームの仕事について、普段の言葉で質問できる。`
- **Body:** `Genos AIは、ワークスペース内のノート、タスク、Todo、予定、議論を読み、現在の状況を根拠リンク付きで答えます。必要なら、会議ノートからタスクや予定を提案させ、確認後に反映できます。`
- **Agent tagline:** `Ask. Review. Follow through.`
- **Example prompts:**
  - `前回の会議で、何が決まりましたか？`
  - `まだ終わっていないフォローを担当者別にまとめてください。`
  - `今週の業務を止めているものは何ですか？`
  - `この会議ノートを、担当と期限を含むタスク計画にしてください。`
  - `合意した期限をカレンダー予定として提案してください。`

### English

- **Eyebrow:** `Genos AI for teams`
- **Title:** `Ask about the team’s work in ordinary language.`
- **Body:** `Genos AI reads the notes, tasks, todos, schedules, and discussions in the workspace and answers with links to the source. When needed, it can propose tasks or calendar events from a meeting note and wait for approval.`
- **Agent tagline:** `Ask. Review. Follow through.`
- **Example prompts:**
  - `What did we decide in the last meeting?`
  - `Group the unfinished follow-ups by owner.`
  - `What is blocking this week’s work?`
  - `Turn this meeting note into a task plan with owners and deadlines.`
  - `Propose calendar events for the deadlines we agreed on.`

## 4.11 `approvalTrust`

### Japanese

- **Eyebrow:** `AI that asks before it acts`
- **Title:** `AIに不慣れなチームほど、「勝手に実行しない」ことが重要です。`
- **Body:** `Genosは、タスク、ノート、Todo、予定への書き込みを実行する前に、変更内容を表示して承認を求めます。AIが提案し、責任を持つ人が判断する設計です。`
- **Three steps:** `業務について依頼` → `作成・変更内容を確認` → `承認したものだけ実行`

### English

- **Eyebrow:** `AI that asks before it acts`
- **Title:** `For teams new to AI, “nothing changes without approval” matters.`
- **Body:** `Before Genos writes to a task, note, todo, or calendar event, it shows the proposed change and asks for approval. The AI proposes; a responsible person decides.`
- **Three steps:** `Ask about the work` → `Review the proposed change` → `Run only what you approve`

## 4.12 `currentAndNext`

### Japanese

#### 現在利用できます

- ノート、タスク、Todo、予定の管理
- チームの進捗、負荷、期限、ブロッカーに関する質問
- AI回答から元の情報へ戻るリンク
- 会議ノート等からタスク計画を提案
- タスク、ノート、Todo、予定の承認付き作成・更新
- UI言語に合わせたAI回答

#### ロードマップ — 現在は未提供

- 「金曜日に思い出させて」等のリマインダー
- カスタムの週次レポート・定期ブリーフ
- 会議前の自動準備と会議後の自動フォロー
- チャットへの送信・返信・リアクション
- 承認前の編集、Undo、より細かな記憶管理UI

### English

#### Available now

- Manage notes, tasks, todos, and schedules
- Ask about team progress, workload, deadlines, and blockers
- Open the source records behind an AI answer
- Propose a task plan from meeting notes and related context
- Create or update tasks, notes, todos, and calendar events through approval
- Receive AI answers in the active interface language

#### On the roadmap — not available today

- “Remind me Friday” and other deferred reminders
- Custom weekly reports and recurring briefs
- Automatic meeting preparation and follow-up
- Sending, replying, or reacting in chat
- Edit-before-approve, undo, and a fuller memory-control interface

## 4.13 `audience`

### Japanese

- **Eyebrow:** `Who it is for`
- **Title:** `毎週同じ確認と転記を繰り返している、小さな業務チームへ。`
- **Items:**
  - `営業会議のフォローを一人が手作業でまとめている`
  - `採用候補者や面談の次の行動が複数の場所に分かれている`
  - `顧客対応や案件進行で、担当・期限・背景が見えにくい`
  - `マーケティング施策の決定と実行が別々に管理されている`
  - `AIを導入したいが、具体的な業務への使い方が分からない`
- **Hook quote:** `前回、結局何をすることになったんだっけ？`
- **Hook line:** `その質問が毎週出るなら、まず一つの定例業務をGenosでつないでください。`

### English

- **Eyebrow:** `Who it is for`
- **Title:** `For small teams that repeat the same follow-up and copy work every week.`
- **Items:**
  - `One person manually converts every sales meeting into follow-up work`
  - `Candidate discussions and next hiring actions live in several places`
  - `Client work lacks a clear view of the owner, deadline, and background`
  - `Marketing decisions and execution are managed separately`
  - `The company wants to use AI but does not have a concrete workflow for it`
- **Hook quote:** `What did we actually agree to do last time?`
- **Hook line:** `If that question appears every week, connect one recurring workflow in Genos first.`

## 4.14 `comparison`

### Japanese

| 項目 | よくある運用 | Genos |
|---|---|---|
| 会議 | 議事録を保存して終了 | ノートをタスク・予定・次回フォローにつなぐ |
| 担当と期限 | チャットや口頭で決まり、後から転記 | AIが提案し、人が確認して反映 |
| 進捗確認 | 担当者へ個別に聞く | タスク、期限、ブロッカーを横断して質問 |
| AI | 仕事と離れた一般チャット | 実際のワークスペース情報を使い、出典付きで回答 |
| 導入 | 会社全体の移行から始める | 一つの定例業務から4週間試す |

### English

| Area | Common workflow | Genos |
|---|---|---|
| Meetings | Save the minutes and stop there | Connect the note to tasks, schedules, and the next follow-up |
| Owners and deadlines | Agree in chat or verbally, then copy later | Let Genos propose the change and have a person approve it |
| Progress checks | Ask each owner separately | Ask across tasks, deadlines, and blockers |
| AI | A general chat assistant outside the workflow | Answers from the actual workspace with links to sources |
| Adoption | Begin with a company-wide migration | Test one recurring workflow for four weeks |

## 4.15 `cta`

### Japanese

- **Title:** `AI導入プロジェクトではなく、一つの業務改善から始める。`
- **Body:** `営業会議、採用レビュー、顧客案件、マーケティング進捗など、毎週繰り返す一つの業務を4週間だけGenosで運用してください。会議後の転記が減るか、未完了の確認が速くなるか、次回会議の質が上がるかを測ります。`
- **Primary CTA:** `デモを試す`
- **Secondary CTA:** `4週間の業務パイロットを相談する`

### English

- **Title:** `Start with one workflow improvement, not an AI transformation project.`
- **Body:** `Choose one recurring process—a sales review, hiring review, client project, or marketing check-in—and run it in Genos for four weeks. Measure whether the team copies less, finds open work faster, and begins the next meeting with clearer context.`
- **Primary CTA:** `Try the demo`
- **Secondary CTA:** `Discuss a four-week workflow pilot`

## 4.16 `faq`

### Japanese

1. **AIの専門知識がなくても使えますか？**  
   はい。業務について普段使う言葉で質問できます。専用のプロンプトを書くことより、「前回何を決めたか」「何が未完了か」といった具体的な業務の質問から始めることを想定しています。

2. **今使っているツールをすべて移行する必要がありますか？**  
   いいえ。最初は会社全体ではなく、一つの定例業務やプロジェクトをGenosで運用することを推奨します。現在のページでは、外部ツールの全履歴が自動的に移行・同期されるとは案内しないでください。

3. **AIが勝手にタスクや予定を変更しませんか？**  
   変更しません。AIがタスク、ノート、Todo、予定の作成・更新を提案した場合、実行前に人の承認が必要です。

4. **Slackや他のチャットへ返信できますか？**  
   現在、Genos AIにはチャットへの送信・返信・リアクション機能はありません。チャット内容の読み取りや、スレッドに関する質問・要約を中心に利用できます。

5. **日本語で使えますか？**  
   はい。日本語UIを選択したユーザーには、Genos AIも日本語で回答するよう設計されています。

### English

1. **Do we need AI expertise to use Genos?**  
   No. Ask ordinary questions about the workflow, such as what was decided or what remains incomplete. The experience should not depend on learning specialized prompting.

2. **Do we need to migrate every tool first?**  
   No. Begin with one recurring workflow or project. The landing page should not imply that all external-tool history is automatically imported or continuously synchronized today.

3. **Can AI change tasks or schedules without permission?**  
   No. Proposed writes to tasks, notes, todos, and calendar events require human approval before they run.

4. **Can Genos reply in Slack or another chat tool?**  
   Not currently. Genos can read supported chat context and answer or summarize, but chat sending, replying, and reacting are not current agent capabilities.

5. **Can the team use Genos in Japanese?**  
   Yes. When the Japanese interface is active, Genos AI is instructed to answer in Japanese as well.

## 4.17 Screenshot plan

1. Hero: a simple team workspace with a meeting note, follow-up tasks, and calendar items.
2. Feature 1: a meeting note with clear decisions.
3. Feature 2: approval card for a task plan or calendar event.
4. Feature 3: weekly-status answer showing blockers and clickable sources.
5. Avoid developer-oriented tool names, model selectors, raw function calls, graph terminology, or GitHub screenshots on this page.

## 4.18 Headline tests

### Japanese alternatives

- `会議を、議事録で終わらせない。`
- `何が決まり、誰が動き、次に何が必要か。すぐに分かるチームへ。`

### English alternatives

- `Do not let the meeting end at the meeting notes.`
- `Know what was decided, who owns it, and what happens next.`

---

# 5. Landing page: Genos for Project and Startup Teams

## 5.1 Page strategy

| Item | Recommendation |
|---|---|
| Route | `/for-projects` with `/for-startups` as an alias or campaign route |
| Primary audience | Three-to-fifteen-person project teams, startups, agencies, product teams, founders, PMs, tech leads, project managers |
| Core job | Keep scope changes, decisions, specifications, tasks, dependencies, and release context connected |
| Primary CTA | Try the demo |
| Secondary CTA | Run a four-week project pilot |
| Best first proof | One feature, launch, or client project |
| Tone | Direct, product-aware, technically credible, honest about limits |
| Avoid | Claiming complete Slack/Notion/Jira migration, automatic relationship reconstruction, chat writes |

## 5.2 SEO and social metadata

### Japanese

- **Page title:** `Genos for Projects | 議論・仕様・タスクをつなぐAIプロジェクトワークスペース`
- **Meta description:** `仕様変更の理由、タスクの背景、依存関係、リリース状況をひとつのワークスペースで追跡。Genos AIが出典リンク付きで答え、タスク計画は確認後に作成します。`
- **OG title:** `すべての決定を、それが生んだ仕事につなげる。`
- **OG description:** `議論・仕様・タスク・依存関係・GitHubの状況を、ひとつのプロジェクト履歴としてたどる。`

### English

- **Page title:** `Genos for Projects | Keep decisions connected to execution`
- **Meta description:** `Trace scope changes, task rationale, dependencies, project status, and selected GitHub pull-request context in one workspace. Ask Genos with source links and approve structured plans before they are created.`
- **OG title:** `Keep every decision connected to the work it creates.`
- **OG description:** `Bring discussions, specifications, tasks, dependencies, and release context into one traceable project history.`

## 5.3 `hero`

### Japanese

- **Badge:** `プロジェクト・スタートアップチーム向け · MVP公開中`
- **Title:** `すべての決定を、それが生んだ仕事につなげる。`
- **Title sub:** `議論・仕様・タスク・依存関係・リリース状況を、ひとつのプロジェクト履歴に。`
- **Lead:** `仕様は更新された。でも、なぜ変わったのかはチャットの中。タスクは残っている。でも、現在も正しいのか分からない。Genosは、会話、ノート、タスクを同じワークスペースに置き、Genos AIが変更理由、ブロッカー、関連作業を根拠リンク付きで答えます。議論からマイルストーンとタスク計画を作る場合も、実行前にチームが確認します。`
- **Primary CTA:** `デモを試す`
- **Secondary CTA:** `プロジェクトパイロットを相談する`
- **Footnote:** `ログインなしで体験できます。無料プランはクレジットカード不要です。現在はWebブラウザのみで利用できます。`

### English

- **Badge:** `For project and startup teams · MVP live`
- **Title:** `Keep every decision connected to the work it creates.`
- **Title sub:** `Bring discussions, specs, tasks, dependencies, and release context into one project history.`
- **Lead:** `The specification changed, but the reason is buried in chat. The task still exists, but nobody knows whether it is still correct. Genos keeps conversations, notes, and tasks in the same workspace. Genos AI answers why scope changed, what is blocked, and which work is related—with links to the source. When it proposes a milestone and task plan, the team reviews it before creation.`
- **Primary CTA:** `Try the demo`
- **Secondary CTA:** `Discuss a project pilot`
- **Footnote:** `Explore without logging in. The free plan requires no credit card. Genos is currently available in a web browser.`

## 5.4 `socialProof`

### Japanese

1. `議論・仕様・タスク・依存関係をひとつのプロジェクトに`
2. `変更理由・ブロッカー・関連PRを、出典付きで確認`
3. `マイルストーンとタスク計画を、承認後に作成`

### English

1. `Keep discussions, specs, tasks, and dependencies in one project`
2. `Trace scope changes, blockers, and related pull requests with sources`
3. `Create milestone and task plans only after approval`

## 5.5 `problem`

### Japanese

- **Eyebrow:** `The project context gap`
- **Title:** `プロジェクトは進むほど、「現在の正解」が分からなくなる。`
- **Body:** `案はチャットで生まれ、仕様はノートに書かれ、実装はタスクとPull Requestで進みます。前提が変わるたびに、それぞれが少しずつずれ、最終的には誰かが正しい経緯を再構成しなければなりません。`
- **Questions:**
  - `結局、何を作ることになっていますか？`
  - `なぜ、スコープが変わったのですか？`
  - `何がブロックされ、何に依存していますか？`
  - `現在のリリースに関係するタスクとPRはどれですか？`
- **Closing:** `検索で関連情報を見つけるだけでは、どの決定が現在も有効かは分かりません。プロジェクトには、情報と情報の間の履歴が必要です。`

#### Problem cards

1. **決定が実行から離れる**  
   チャットで決まったことが、仕様やタスクへ移る途中で背景を失う。
2. **タスクが古い前提を持ち続ける**  
   スコープが変わっても、変更理由と影響範囲が関連作業へ伝わらない。
3. **キャッチアップが考古学になる**  
   新しいメンバーや休暇明けの担当者が、複数の場所から経緯を再構成する。

### English

- **Eyebrow:** `The project context gap`
- **Title:** `As a project moves forward, the current truth becomes harder to find.`
- **Body:** `An idea begins in chat, a specification is written in a note, and implementation moves through tasks and pull requests. Every change shifts those records slightly apart until someone has to reconstruct the correct history.`
- **Questions:**
  - `What are we actually supposed to build?`
  - `Why did the scope change?`
  - `What is blocked, and what does it depend on?`
  - `Which tasks and pull requests relate to the current release?`
- **Closing:** `Finding relevant information is not enough to know which decision is still valid. A project needs a traceable history between its records.`

#### Problem cards

1. **Decisions separate from execution**  
   A choice made in chat loses its rationale while becoming a specification or task.
2. **Tasks keep outdated assumptions**  
   Scope changes, but the reason and impact do not reach all related work.
3. **Catch-up becomes archaeology**  
   New members and returning teammates reconstruct the project from several different places.

## 5.6 `workflow`

### Japanese

- **Eyebrow:** `A connected delivery loop`
- **Title:** `議論からリリースまで、変更の理由を切らさない。`
- **Body:** `Genosは、会話、決定、仕様、タスク、依存関係、進捗を、同じプロジェクトの流れとして扱います。`

```text
議論
  ↓
決定
  ↓
仕様・ノート
  ↓
タスク・依存関係
  ↓
実装・Pull Request
  ↓
結果・次の変更
```

### English

- **Eyebrow:** `A connected delivery loop`
- **Title:** `Keep the reason for change intact from discussion to release.`
- **Body:** `Genos treats conversations, decisions, specifications, tasks, dependencies, and progress as parts of the same project history.`

```text
Discussion
  ↓
Decision
  ↓
Specification or note
  ↓
Tasks and dependencies
  ↓
Implementation and pull request
  ↓
Result and next change
```

## 5.7 `solution`

### Japanese

- **Eyebrow:** `Context native by design`
- **Title:** `別々のツールを後から検索するのではなく、仕事の関係を最初から残す。`
- **Body:** `Genosでは、会話、ノート、タスクを同じワークスペースに置き、関連情報へ戻れる状態を作ります。Genos AIは、タスク、依存関係、プロジェクト、マイルストーン、スプリント、GitHub PR等を読み、現在の状況を出典付きで答えます。計画の作成や更新は、承認フローを通じて実行します。`

### English

- **Eyebrow:** `Context native by design`
- **Title:** `Do not search disconnected tools after the fact. Preserve the relationship while the work happens.`
- **Body:** `Genos keeps conversations, notes, and tasks in the same workspace so related records remain traceable. Genos AI can read tasks, dependencies, projects, milestones, sprints, selected GitHub pull-request data, and more, then answer with sources. Plans and updates run through an approval flow.`

## 5.8 `features`

### Feature 1 — Connected Discussion / つながった議論

**Japanese subtitle:** `決定の背景を、仕様とタスクからたどれる状態に`  
**Japanese bullets:**

- `チャンネル、DM、スレッドをプロジェクトの会話として管理`
- `チャット、ノート、タスクを同じワークスペースに置く`
- `長いスレッドを要約し、内容について続けて質問`

**English subtitle:** `Keep the decision history reachable from specifications and tasks`  
**English bullets:**

- `Manage channels, DMs, and threads as part of project work`
- `Keep chat, notes, and tasks in the same workspace`
- `Summarize a long thread and ask follow-up questions`

### Feature 2 — Structured Execution / 構造化された実行計画

**Japanese subtitle:** `議論から、マイルストーン・タスク・依存関係を提案`  
**Japanese bullets:**

- `タスク、担当、期限、状態、コメントを管理`
- `ブロッカー、依存関係、stale task、throughputを確認`
- `複合タスク計画を一度の承認で作成`

**English subtitle:** `Turn a discussion into milestones, tasks, and dependencies`  
**English bullets:**

- `Manage tasks, owners, deadlines, status, and comments`
- `Review blockers, dependencies, stale tasks, and throughput`
- `Create a structured task plan through one approval`

### Feature 3 — Project Intelligence / プロジェクトの状況を読むAI

**Japanese subtitle:** `現在の計画、変更理由、関連作業を、根拠付きで確認`  
**Japanese bullets:**

- `プロジェクト、マイルストーン、スプリント、チーム状況を横断`
- `GitHub PRのコメント、ファイル、レビュー、コミットを読み取り`
- `回答から元のタスク、ノート、チャットへ戻れる`

**English subtitle:** `Ask about the current plan, why it changed, and which work is related`  
**English bullets:**

- `Ask across projects, milestones, sprints, and team activity`
- `Read selected GitHub pull-request comments, files, reviews, and commits`
- `Open the tasks, notes, and chats behind the answer`

## 5.9 `context`

### Japanese

- **Eyebrow:** `Retrieval is not project history`
- **Title:** `関連する情報ではなく、現在の判断を説明する情報を見つける。`
- **Body:** `古い仕様も、変更後の仕様も、検索上はどちらも関連しています。重要なのは、どの議論がタスクを作り、どの決定が前提を変え、どの依存関係が今も作業を止めているかです。Genosは、保存されたプロジェクト情報を横断し、答えの根拠へ戻れるようにします。`
- **Points:**
  - `タスク、依存関係、ブロッカーを一緒に確認`
  - `プロジェクト、マイルストーン、スプリントの状況を横断`
  - `GitHub PRと関連作業の文脈を確認`
  - `回答から元の議論・仕様・タスクを開く`

### English

- **Eyebrow:** `Retrieval is not project history`
- **Title:** `Find the record that explains the current decision, not only something relevant.`
- **Body:** `An old specification and its replacement may both be relevant to a search. What matters is which discussion created the task, which decision changed the assumption, and which dependency still blocks the work. Genos answers across the project records it can access and lets you open the sources.`
- **Points:**
  - `Review tasks, dependencies, and blockers together`
  - `Ask across projects, milestones, and sprints`
  - `Inspect selected GitHub pull-request context`
  - `Open the discussion, specification, or task behind the answer`

## 5.10 `ai`

### Japanese

- **Eyebrow:** `Genos AI for projects`
- **Title:** `現在の正しい計画と、その理由を質問できる。`
- **Body:** `Genos AIは、会話、ノート、タスク、依存関係、プロジェクト状況、選択されたGitHub情報を横断して答えます。長い履歴を探し直す代わりに、まず要約を受け取り、必要な出典を開けます。新しい計画の作成は、チームの承認後に実行されます。`
- **Agent tagline:** `Ask. Trace. Execute with approval.`
- **Example prompts:**
  - `結局、現在は何を作ることになっていますか？`
  - `なぜ、この機能のスコープが変わったのですか？`
  - `何がブロックされ、どのタスクに依存していますか？`
  - `この議論から、マイルストーンとタスク計画を提案してください。`
  - `現在のリリースに関係するタスクとPull Requestをまとめてください。`

### English

- **Eyebrow:** `Genos AI for projects`
- **Title:** `Ask for the current plan—and the history that explains it.`
- **Body:** `Genos AI answers across conversations, notes, tasks, dependencies, project status, and selected GitHub context. Instead of reconstructing weeks of history, get a grounded summary first and open the sources that matter. New plans are created only after team approval.`
- **Agent tagline:** `Ask. Trace. Execute with approval.`
- **Example prompts:**
  - `What are we actually supposed to build now?`
  - `Why did the scope of this feature change?`
  - `What is blocked, and which tasks does it depend on?`
  - `Propose a milestone and task plan from this discussion.`
  - `Summarize the tasks and pull requests related to the current release.`

## 5.11 `approvalTrust`

### Japanese

- **Eyebrow:** `Control before automation`
- **Title:** `計画を速く作っても、実行権限はチームに残す。`
- **Body:** `Genosは、タスク計画や更新を提案できますが、書き込み前に内容を表示します。チームが確認し、承認した変更だけが実行されます。Autonomousな変更は現在の製品方針ではありません。`

### English

- **Eyebrow:** `Control before automation`
- **Title:** `Create plans faster without giving up team control.`
- **Body:** `Genos can propose a task plan or update, but it shows the change before writing. Only the changes approved by the team are executed. Autonomous writes are not part of the current product policy.`

## 5.12 `currentAndNext`

### Japanese

#### 現在利用できます

- Chat、Note、Taskを同じワークスペースで管理
- タスク依存関係、ブロッカー、stale task、throughputの確認
- プロジェクト、マイルストーン、スプリント、チーム状況の読み取り
- GitHub PRのコメント、ファイル、レビュー、コミットの読み取り
- マイルストーン、タスクツリー、依存関係を含む計画の承認付き作成
- 出典リンク付きAI回答と長文要約

#### ロードマップ — 現在は未提供

- チャットへの送信、返信、リアクション
- TaskやCalendar画面から直接Ask Genosする入口
- 書き込み後に作成物をすぐ開く統一導線
- AIによるProject / Folder / Sprint等のより広い整理
- 承認前の編集、Undo、過去時点のtime-travel

### English

#### Available now

- Manage chat, notes, and tasks in the same workspace
- Review task dependencies, blockers, stale work, and throughput
- Read project, milestone, sprint, and team-status information
- Read selected GitHub pull-request comments, files, reviews, and commits
- Create an approved plan containing a milestone, task tree, and dependencies
- Receive source-linked AI answers and summarize long content

#### On the roadmap — not available today

- Sending, replying, or reacting in chat
- “Ask Genos” entry points directly on task and calendar surfaces
- A consistent link to open every item created by an agent write
- Broader AI organization of projects, folders, sprints, and related structures
- Edit-before-approve, undo, and time-travel views

## 5.13 `audience`

### Japanese

- **Eyebrow:** `Who it is for`
- **Title:** `変更が多く、判断理由と実行が離れやすいプロジェクトへ。`
- **Items:**
  - `一つの機能について、議論・仕様・実装が何度も変わるスタートアップ`
  - `複数の顧客案件を少人数で進めるAgency`
  - `依存関係やブロッカーを日常的に管理するプロジェクトチーム`
  - `新しいメンバーのキャッチアップに時間がかかるチーム`
  - `AI検索だけでなく、計画作成まで支援してほしいFounderやPM`
- **Hook quote:** `結局、いま何を作るのが正しいんだっけ？`
- **Hook line:** `その答えが複数の場所に分かれているなら、一つのfeatureやclient projectでGenosを試してください。`

### English

- **Eyebrow:** `Who it is for`
- **Title:** `For projects where decisions change quickly and execution loses the reason behind them.`
- **Items:**
  - `Startups where a feature moves repeatedly between discussion, specification, and implementation`
  - `Agencies running several client projects with a small team`
  - `Project teams that manage dependencies and blockers every day`
  - `Teams that spend too long onboarding new members into project history`
  - `Founders and PMs who want AI to help build plans, not only search`
- **Hook quote:** `What are we actually supposed to build now?`
- **Hook line:** `If the answer is spread across several places, test Genos on one feature or client project.`

## 5.14 `comparison`

### Japanese

| 項目 | 分散したプロジェクト | Genos |
|---|---|---|
| 議論 | チャットに流れ、後から探す | ノート・タスクと同じワークスペースで保持 |
| 仕様 | 決定後に別の場所へ転記 | 背景の議論と実行作業を一緒にたどる |
| タスク | 何をするかだけが残る | 依存関係、ブロッカー、関連情報と一緒に確認 |
| 計画作成 | PMが手作業でタスクへ分解 | Genosが構造化案を作り、チーム承認後に作成 |
| AI | 複数ツールの関連情報を検索 | プロジェクト情報を横断し、出典付きで回答 |

### English

| Area | Scattered project | Genos |
|---|---|---|
| Discussion | Scrolls away in chat and must be found later | Lives in the same workspace as notes and tasks |
| Specification | Copied somewhere else after the decision | Remains traceable with the discussion and execution work |
| Tasks | Preserve only what to do | Review dependencies, blockers, and related context together |
| Planning | A PM manually decomposes the work | Genos proposes a structured plan and creates it after approval |
| AI | Searches for relevant fragments across tools | Answers across project records and links to the sources |

## 5.15 `cta`

### Japanese

- **Title:** `会社全体ではなく、一つのfeature・launch・client projectで試す。`
- **Body:** `4週間のパイロットでは、議論、仕様、タスク、依存関係、進捗確認を一つのプロジェクトで運用します。変更理由を探す時間、キャッチアップ時間、計画作成の負荷が減るかを確認してください。`
- **Primary CTA:** `デモを試す`
- **Secondary CTA:** `4週間のプロジェクトパイロットを相談する`

### English

- **Title:** `Test one feature, launch, or client project—not the entire company.`
- **Body:** `For four weeks, keep the discussion, specification, tasks, dependencies, and status checks inside one project. Measure whether the team spends less time finding the reason for change, catching up, and manually building plans.`
- **Primary CTA:** `Try the demo`
- **Secondary CTA:** `Discuss a four-week project pilot`

## 5.16 `faq`

### Japanese

1. **Slack、Notion、Jiraのデータを自動で統合しますか？**  
   このページでは、外部ツールの全履歴が自動的に移行・同期されるとは案内しないでください。現在の強みは、Genos内のChat、Note、Taskを同じワークスペースで扱い、対応している情報をAIが横断できることです。

2. **Genos AIはどのようなプロジェクト情報を読めますか？**  
   対応する範囲では、タスク、依存関係、ブロッカー、プロジェクト、マイルストーン、スプリント、チーム状況、予定、選択されたGitHub Pull Request情報などを読めます。

3. **議論からタスク計画を作れますか？**  
   はい。Genosはマイルストーン、タスクツリー、依存関係を含む構造化計画を提案できます。作成前に内容を確認し、承認する必要があります。

4. **チャットへ返信できますか？**  
   現在、Genos AIはチャットメッセージの送信、返信、リアクションを行えません。チャットの読み取り、要約、質問が中心です。

5. **AIがプロジェクトを自動で変更しますか？**  
   いいえ。タスク、ノート、Todo、予定への書き込みはすべて承認付きです。Autonomousな書き込みは現在の方針ではありません。

### English

1. **Does Genos automatically combine all Slack, Notion, and Jira data?**  
   The page should not imply automatic migration or continuous synchronization of every external-tool history. The current strength is keeping Genos chat, notes, and tasks in one workspace and letting AI work across supported information.

2. **What project information can Genos AI read?**  
   Within its supported scope, it can read tasks, dependencies, blockers, projects, milestones, sprints, team status, schedules, and selected GitHub pull-request information.

3. **Can it turn a discussion into a task plan?**  
   Yes. Genos can propose a structured plan containing a milestone, task tree, and dependencies. The team reviews and approves it before creation.

4. **Can it reply in chat?**  
   Not currently. Genos AI can read supported chat context, summarize it, and answer questions, but it cannot send, reply, or react.

5. **Can AI change the project automatically?**  
   No. Writes to tasks, notes, todos, and calendar events are approval-gated. Autonomous writes are not the current product policy.

## 5.17 Screenshot plan

1. Hero: project workspace with chat, a specification note, and related tasks.
2. Feature 1: thread summary or connected chat view.
3. Feature 2: milestone and task-plan proposal with dependency visualization or approval card.
4. Feature 3: answer about blockers or release context with source links; optionally show real GitHub PR context.
5. Do not show chat sending, task-surface “Ask Genos,” undo, or broad project-creation controls until shipped.

## 5.18 Headline tests

### Japanese alternatives

- `現在の計画と、そこに至った理由を、同じ場所で。`
- `「なぜこのタスクがあるのか」を、探さなくてよいプロジェクトへ。`

### English alternatives

- `Keep the current plan and the history behind it in the same place.`
- `Build a project where every task can keep its why.`

---

# 6. Landing page: Genos for Students

## 6.1 Page strategy

| Item | Recommendation |
|---|---|
| Route | `/for-students` |
| Primary audience | University students, graduate students, seminars, study groups, group assignments, learning communities |
| Core job | Connect what was learned, what is due, where the learner struggled, and what to study next |
| Primary CTA | Try Genos free |
| Secondary CTA | See the study workflow |
| Best first proof | One course or study theme used for four weeks |
| Tone | Clear, encouraging, outcome-oriented, non-corporate |
| Avoid | Team-operations jargon, company-tool comparisons, PDF-reading claims, “AI does your assignment” framing |

## 6.2 SEO and social metadata

### Japanese

- **Page title:** `Genos for Students | ノート・課題・予定をつなぐAI学習ワークスペース`
- **Meta description:** `授業ノート、課題、Todo、予定、振り返りをひとつの学習履歴に。Genos AIが根拠リンク付きで今週の学びと次に復習すべきことを整理します。`
- **OG title:** `学んだことを、次に学ぶことへつなげる。`
- **OG description:** `ノート・課題・予定・振り返りを、ひとつの学習履歴に。無料プランはクレジットカード不要。`

### English

- **Page title:** `Genos for Students | Connect notes, assignments, and study plans`
- **Meta description:** `Keep course notes, assignments, todos, schedules, and reflections in one learning history. Ask Genos what you learned, what is due, and what to review next—with links to the source.`
- **OG title:** `Turn what you learned into what to study next.`
- **OG description:** `Keep notes, assignments, schedules, and reflection connected in one learning workspace. Free plan, no credit card required.`

## 6.3 `hero`

### Japanese

- **Badge:** `大学生・大学院生・学習グループ向け · 無料プランあり`
- **Title:** `学んだことを、次に学ぶことへつなげる。`
- **Title sub:** `ノート・課題・予定・振り返りを、ひとつの学習履歴に。`
- **Lead:** `授業ノートはある。課題の期限もカレンダーにある。それでも、今週何を理解し、どこでつまずき、次に何を復習すべきかは分かりにくい。Genosは、ノート、タスク、Todo、予定、学習の会話をひとつのワークスペースに置き、Genos AIが自分の記録をもとに根拠リンク付きで答えます。`
- **Primary CTA:** `無料で試す`
- **Secondary CTA:** `学習フローを見る`
- **Footnote:** `ログインなしでデモを体験できます。無料プランはクレジットカード不要です。現在はWebブラウザのみで利用できます。`

### English

- **Badge:** `For university students, graduate students, and study groups · Free plan available`
- **Title:** `Turn what you learned into what to study next.`
- **Title sub:** `Keep notes, assignments, schedules, and reflection in one learning history.`
- **Lead:** `You have the lecture notes and the assignment deadline is on a calendar, but it is still hard to see what you understood, where you struggled, and what to review next. Genos keeps notes, tasks, todos, schedules, and study discussions in one workspace. Genos AI answers from your own records and links back to the source.`
- **Primary CTA:** `Try Genos free`
- **Secondary CTA:** `See the study workflow`
- **Footnote:** `Explore the demo without logging in. The free plan requires no credit card. Genos is currently available in a web browser.`

## 6.4 `socialProof`

### Japanese

1. `授業ノート・課題・Todo・予定をひとつに`
2. `AIの回答から、自分の元のノートへ戻れる`
3. `一つの授業から無料で始められる`

### English

1. `Keep course notes, assignments, todos, and schedules together`
2. `Open your original notes from an AI answer`
3. `Start free with one course`

## 6.5 `problem`

### Japanese

- **Eyebrow:** `The learning gap`
- **Title:** `ノートを取ることと、学びを振り返れることは違う。`
- **Body:** `授業ごとにノートを取り、課題を管理し、試験前に復習する。それでも情報が別々に残ると、「何が分かっていないのか」を見つけるために、最初から読み返すことになります。`
- **Questions:**
  - `今週、何を学びましたか？`
  - `どの考え方で、繰り返しつまずいていますか？`
  - `次に提出する課題は何ですか？`
  - `試験前に、どのノートを復習すべきですか？`
- **Closing:** `学習の記録は、保存するためではなく、自分の次の行動を決めるために使えるべきです。`

#### Problem cards

1. **ノートが授業ごとに孤立する**  
   関連する概念や過去の疑問が別のページに残り、学期全体のつながりが見えない。
2. **課題が学びから離れる**  
   期限は分かっても、どのノートや理解不足に関係する課題なのかが分からない。
3. **復習が最初からの読み直しになる**  
   何を理解し、何に迷ったかが整理されず、試験前に大量の情報を再確認する。

### English

- **Eyebrow:** `The learning gap`
- **Title:** `Taking notes is not the same as being able to reflect on what you learned.`
- **Body:** `You take notes for each class, track assignments, and review before an exam. When those records remain separate, finding what you still do not understand means reading everything again from the beginning.`
- **Questions:**
  - `What did I learn this week?`
  - `Which concepts do I keep struggling with?`
  - `What assignment is due next?`
  - `Which notes should I review before the exam?`
- **Closing:** `A learning record should not exist only for storage. It should help decide the learner’s next action.`

#### Problem cards

1. **Notes stay isolated by class**  
   Related concepts and earlier questions remain on different pages, hiding the larger learning path.
2. **Assignments separate from learning**  
   The deadline is clear, but the notes and knowledge gaps behind the assignment are not.
3. **Review becomes rereading everything**  
   Without a record of what was understood or confusing, exam preparation begins from zero.

## 6.6 `workflow`

### Japanese

- **Eyebrow:** `A connected learning loop`
- **Title:** `一つの授業で、学ぶ・取り組む・振り返るをつなぐ。`
- **Body:** `Genosを学期全体へ広げる前に、一つの授業または研究テーマで使います。`

```text
授業・読書
  ↓
ノート
  ↓
疑問
  ↓
課題・練習・Todo
  ↓
結果・フィードバック
  ↓
次の学習計画
```

### English

- **Eyebrow:** `A connected learning loop`
- **Title:** `Connect learning, practice, and reflection in one course.`
- **Body:** `Before using Genos for an entire semester, begin with one course or study theme.`

```text
Lecture or reading
  ↓
Note
  ↓
Question
  ↓
Assignment, practice, or todo
  ↓
Result and feedback
  ↓
Next study plan
```

## 6.7 `solution`

### Japanese

- **Eyebrow:** `A workspace for your own learning history`
- **Title:** `ノート、課題、予定をつなぎ、自分の学習記録へ質問する。`
- **Body:** `Genosは、授業ノート、課題タスク、Todo、予定、グループでの会話を同じワークスペースに置きます。Genos AIは、自分が保存した情報を横断して回答し、元のノートやタスクへのリンクを返します。長いノートを要約し、続けて疑問点を確認できます。`

### English

- **Eyebrow:** `A workspace for your own learning history`
- **Title:** `Connect notes, assignments, and schedules—then ask your learning record.`
- **Body:** `Genos keeps course notes, assignment tasks, todos, schedules, and study-group discussions in the same workspace. Genos AI answers across the information you have stored and links back to the original notes or tasks. You can summarize a long note and continue with follow-up questions.`

## 6.8 `features`

### Feature 1 — Course Notes / 授業ノート

**Japanese subtitle:** `授業ごとの記録を、学期全体の学びにつなげる`  
**Japanese bullets:**

- `講義ノート、読書メモ、疑問、振り返りを保存`
- `長いノートを要約し、内容について質問`
- `グループ課題では、共同ノートとして利用`

**English subtitle:** `Connect individual class records into a larger learning history`  
**English bullets:**

- `Keep lecture notes, reading notes, questions, and reflections`
- `Summarize a long note and ask questions about it`
- `Use collaborative notes for a group assignment or study group`

### Feature 2 — Assignments and Time / 課題と予定

**Japanese subtitle:** `何を、いつまでに、どの順番で進めるかを整理`  
**Japanese bullets:**

- `課題、練習、Todo、期限、予定を管理`
- `自分の未完了作業と次の期限を質問`
- `Action対応プランでは、学習計画のタスク・予定化を確認後に実行`

**English subtitle:** `Organize what to do, by when, and in what order`  
**English bullets:**

- `Manage assignments, practice tasks, todos, deadlines, and schedules`
- `Ask what remains incomplete and which deadline comes next`
- `On plans with actions enabled, review and approve creation of study tasks or calendar events`

### Feature 3 — Study AI with Sources / 根拠へ戻れる学習AI

**Japanese subtitle:** `自分の記録をもとに質問し、元のノートを確認`  
**Japanese bullets:**

- `ノート、タスク、Todo、予定、会話を横断して質問`
- `回答から元の記録へ戻れるリンク`
- `自分が理解したこと、迷ったこと、次に確認することを整理`

**English subtitle:** `Ask from your own records and return to the original note`  
**English bullets:**

- `Ask across notes, tasks, todos, schedules, and discussions`
- `Follow links from an answer to the original record`
- `Organize what you understood, what was confusing, and what to review next`

## 6.9 `context`

### Japanese

- **Eyebrow:** `AI grounded in your study record`
- **Title:** `一般的な答えだけでなく、自分が何を学んだかを確認する。`
- **Body:** `一般的なAIは、ある概念を説明できます。しかし、自分が授業でどこまで扱い、どのノートで迷い、どの課題が残っているかは、自分の学習記録がなければ分かりません。Genosは、ワークスペースに保存した情報から答え、元の記録へのリンクを返します。`
- **Points:**
  - `自分の授業ノートと課題に基づいて質問`
  - `回答から元のノートへ戻って確認`
  - `期限と学習内容を一緒に見る`
  - `一人でも、学習グループでも利用`

### English

- **Eyebrow:** `AI grounded in your study record`
- **Title:** `Do not ask only for a general explanation. Ask what you learned.`
- **Body:** `A general AI can explain a concept, but it cannot know how far your class covered it, where your own notes became confusing, or which assignment remains open without access to your learning record. Genos answers from the information stored in your workspace and links back to the original records.`
- **Points:**
  - `Ask from your own course notes and assignments`
  - `Return to the original note behind an answer`
  - `View deadlines together with the learning context`
  - `Use it individually or with a study group`

## 6.10 `ai`

### Japanese

- **Eyebrow:** `Genos AI for learning`
- **Title:** `今週の学びと、次に復習すべきことを質問できる。`
- **Body:** `Genos AIは、自分のワークスペースに保存したノート、課題、Todo、予定、会話を読み、根拠リンク付きで答えます。AIの答えをそのまま提出物として使うのではなく、自分の記録を振り返り、次の学習行動を決めるために使います。`
- **Agent tagline:** `Learn. Reflect. Continue.`
- **Example prompts:**
  - `今週、何を学びましたか？`
  - `どの概念で、繰り返しつまずいていますか？`
  - `次の締切までに終えるべき課題は何ですか？`
  - `このノートを要約し、復習すべきポイントを挙げてください。`
  - `自分のノートと期限をもとに、今週の学習計画を提案してください。`

### English

- **Eyebrow:** `Genos AI for learning`
- **Title:** `Ask what you learned this week and what to review next.`
- **Body:** `Genos AI reads the notes, assignments, todos, schedules, and discussions stored in your workspace and answers with source links. Use it to reflect on your own record and decide the next study action—not to replace the work required by a course.`
- **Agent tagline:** `Learn. Reflect. Continue.`
- **Example prompts:**
  - `What did I learn this week?`
  - `Which concepts do I keep struggling with?`
  - `What assignments must I finish before the next deadline?`
  - `Summarize this note and list the points I should review.`
  - `Propose a study plan for this week from my notes and deadlines.`

## 6.11 `approvalTrust`

### Japanese

- **Eyebrow:** `Your plan stays yours`
- **Title:** `AIが課題や予定を勝手に変更することはありません。`
- **Body:** `Action対応プランでGenosにタスクや予定の作成を依頼した場合も、実行前に内容を確認します。自分で承認するまで、学習計画は変更されません。`

### English

- **Eyebrow:** `Your plan stays yours`
- **Title:** `Genos does not change assignments or schedules on its own.`
- **Body:** `On plans with actions enabled, a request to create tasks or calendar events still produces a proposal first. Nothing changes until you approve it.`

## 6.12 `currentAndNext`

### Japanese

#### 現在利用できます

- ノート、タスク、Todo、予定を同じワークスペースで管理
- ノート、課題、予定、会話を横断したAI回答
- 回答から元の情報へ戻れるリンク
- 長いノートやスレッドの要約
- UI言語に合わせた回答
- 無料プランとログイン不要デモ

#### ロードマップ — 現在は未提供

- AIへの質問に講義PDFや画像を直接添付
- ワークスペース内の全教材・添付資料を横断検索
- 課題期限や復習のリマインダー
- 学生向けの専用オンボーディングと例示プロンプト
- カスタムの週次学習ブリーフ

### English

#### Available now

- Manage notes, tasks, todos, and schedules in the same workspace
- Ask across notes, assignments, schedules, and discussions
- Open the original record behind an AI answer
- Summarize long notes and threads
- Receive answers in the active interface language
- Use a free plan and a no-login demo

#### On the roadmap — not available today

- Attach a lecture PDF or image directly to an AI question
- Search across every course material and attachment in the workspace
- Assignment and review reminders
- Student-specific onboarding and example prompts
- Custom recurring weekly study briefs

## 6.13 `audience`

### Japanese

- **Eyebrow:** `Who it is for`
- **Title:** `ノートは取っているのに、学期全体の学びがつながらない人へ。`
- **Items:**
  - `複数の授業で、ノートと課題の管理が分かれている大学生`
  - `研究テーマと日々のタスクを一緒に整理したい大学院生`
  - `試験前に大量のノートを最初から読み直している学生`
  - `ゼミ、勉強会、グループ課題で記録と担当を共有したいチーム`
  - `一般的なAIの答えより、自分の学習履歴を振り返りたい人`
- **Hook quote:** `今週、結局何を理解できたんだろう？`
- **Hook line:** `その答えを自分のノートと課題から確かめたいなら、一つの授業でGenosを試してください。`

### English

- **Eyebrow:** `Who it is for`
- **Title:** `For students who take notes but still cannot see how the semester fits together.`
- **Items:**
  - `University students whose course notes and assignment tracking are separate`
  - `Graduate students organizing a research theme and daily work`
  - `Students who reread every note from the beginning before an exam`
  - `Seminars, study groups, and group assignments sharing records and responsibilities`
  - `Learners who want to reflect on their own history, not only receive a general AI answer`
- **Hook quote:** `What did I actually understand this week?`
- **Hook line:** `If you want to answer that from your own notes and assignments, test Genos with one course.`

## 6.14 `comparison`

### Japanese

| 項目 | 分散した学習管理 | Genos |
|---|---|---|
| ノート | 授業ごとに保存し、後で読み返す | 課題・予定・疑問と同じワークスペースに置く |
| 課題 | 期限だけを別のTodoやカレンダーで管理 | 学習内容と一緒に確認 |
| 振り返り | 試験前に最初から読み直す | 今週の学び、迷い、次の復習を質問 |
| AI | 一般的な説明を受け取る | 自分の保存した記録を使い、出典付きで回答 |
| 開始方法 | すべての授業を整理してから使う | 一つの授業から無料で始める |

### English

| Area | Scattered study setup | Genos |
|---|---|---|
| Notes | Store them by class and reread later | Keep them beside assignments, schedules, and questions |
| Assignments | Track only the deadline in a separate todo or calendar | Review the deadline together with the learning context |
| Reflection | Reread everything before the exam | Ask what you learned, where you struggled, and what to review |
| AI | Receive a general explanation | Answer from your own records with links to sources |
| Starting | Organize every course before using the system | Begin free with one course |

## 6.15 `cta`

### Japanese

- **Title:** `一つの授業を、4週間だけGenosでつないでみる。`
- **Body:** `授業ノート、課題、Todo、予定、週次の振り返りを一つのワークスペースに置いてください。試験前の探し直しが減るか、次に勉強することが明確になるかを確かめられます。`
- **Primary CTA:** `無料で試す`
- **Secondary CTA:** `学習フローを見る`

### English

- **Title:** `Connect one course in Genos for four weeks.`
- **Body:** `Keep the course notes, assignments, todos, schedule, and weekly reflection in one workspace. See whether you spend less time searching before an exam and can decide what to study next more clearly.`
- **Primary CTA:** `Try Genos free`
- **Secondary CTA:** `See the study workflow`

## 6.16 `faq`

### Japanese

1. **無料で使えますか？**  
   はい。無料プランがあり、クレジットカードは不要です。プランによってAI利用量や、AIがタスク・予定へ書き込める範囲が異なります。

2. **講義PDFやスライドを直接読ませられますか？**  
   現在、AIへの質問にPDFや画像を直接添付する機能と、ワークスペース内の全教材を横断検索する機能は未提供です。ファイルを質問へ添付する機能はロードマップに含まれています。

3. **課題のリマインダーを送れますか？**  
   現在、予定や期限を管理することはできますが、「金曜日に思い出させて」のように後から自動で戻ってくるリマインダー機能は未提供です。

4. **グループ課題でも使えますか？**  
   はい。会話、共同ノート、タスクを同じワークスペースで管理できるため、ゼミ、勉強会、グループ課題にも利用できます。

5. **Genosに課題を解かせるためのサービスですか？**  
   主な目的は、自分のノート、課題、予定、振り返りをつなぎ、学習履歴を理解しやすくすることです。授業や大学のルールに従い、AIの回答は必ず元の資料と自分の理解で確認してください。

### English

1. **Is Genos free for students?**  
   A free plan is available with no credit card required. AI usage and the ability for the agent to write tasks or calendar events vary by plan.

2. **Can I give it a lecture PDF or slide deck directly?**  
   Not yet through the AI question flow. Direct PDF or image attachment and search across all course materials are roadmap items.

3. **Can it remind me about an assignment later?**  
   You can manage tasks, todos, schedules, and deadlines today, but a deferred reminder such as “remind me Friday” is not currently available.

4. **Can a study group or group assignment use it?**  
   Yes. Chat, collaborative notes, and tasks can live in the same workspace, making Genos suitable for seminars, study groups, and group assignments.

5. **Is Genos meant to do my assignments for me?**  
   Its main purpose is to connect your notes, assignments, schedules, and reflection so you can understand your own learning history. Follow course rules and verify AI answers against the original material and your own reasoning.

## 6.17 Screenshot plan

1. Hero: a clean course workspace with a note, assignment tasks, todos, and calendar context.
2. Feature 1: readable lecture note with a summary action.
3. Feature 2: assignment list and calendar; if showing an agent action, show the approval step.
4. Feature 3: “What did I learn this week?” answer with links to original notes.
5. Avoid corporate dashboards, GitHub, workload charts, raw agent tool names, PDF upload, or reminder UI on this page.

## 6.18 Headline tests

### Japanese alternatives

- `ノートを残すだけでなく、次に学ぶことを見つける。`
- `授業・課題・振り返りを、ひとつの学習履歴に。`

### English alternatives

- `Do more than keep notes. Decide what to learn next.`
- `Turn classes, assignments, and reflection into one learning history.`

---

# 7. Recommended generic homepage bridge

The generic homepage should not attempt to contain all four segment narratives. It should explain the common product thesis and route users to the most relevant page.

## 7.1 Generic hero

### Japanese

- **Badge:** `MVP公開中 · 仕事・研究・学習をつなぐAIワークスペース`
- **Title:** `仕事には、経緯がある。Genosは、そのつながりを残す。`
- **Title sub:** `会話・ノート・タスク・予定を、ひとつのワークスペースに。`
- **Lead:** `何を話し、何を記録し、何を実行し、何が起きたのか。Genosは、その流れを同じワークスペースに置き、AIが根拠へのリンク付きで振り返れるようにします。研究、チーム業務、プロジェクト、学習。それぞれの使い方から選んでください。`
- **Primary CTA:** `デモを試す`
- **Secondary CTA:** `自分に合う使い方を見る`

### English

- **Badge:** `MVP live · An AI workspace for connected work, research, and learning`
- **Title:** `Your work has a history. Genos keeps it connected.`
- **Title sub:** `Bring conversations, notes, tasks, and schedules into one workspace.`
- **Lead:** `What was discussed, what was recorded, what was done, and what happened next should remain traceable. Genos keeps that flow in one workspace and lets AI answer with links to the source. Choose the workflow that matches your research, team, project, or studies.`
- **Primary CTA:** `Try the demo`
- **Secondary CTA:** `Find your use case`

## 7.2 Audience route cards

### Research

- **Japanese title:** `研究者・研究チーム`
- **Japanese line:** `実験、結果、学び、次の実験をつなぐ。`
- **Japanese CTA:** `研究での使い方を見る`
- **English title:** `Researchers and labs`
- **English line:** `Connect experiments, results, learning, and the next decision.`
- **English CTA:** `See Genos for research`

### Teams

- **Japanese title:** `非テックを含む業務チーム`
- **Japanese line:** `会議、決定、担当、期限、フォローをつなぐ。`
- **Japanese CTA:** `チーム業務での使い方を見る`
- **English title:** `General business teams`
- **English line:** `Connect meetings, decisions, owners, deadlines, and follow-ups.`
- **English CTA:** `See Genos for teams`

### Projects

- **Japanese title:** `プロジェクト・スタートアップ`
- **Japanese line:** `議論、仕様、タスク、依存関係、リリースをつなぐ。`
- **Japanese CTA:** `プロジェクトでの使い方を見る`
- **English title:** `Projects and startups`
- **English line:** `Connect discussions, specifications, tasks, dependencies, and releases.`
- **English CTA:** `See Genos for projects`

### Students

- **Japanese title:** `大学生・大学院生`
- **Japanese line:** `ノート、課題、予定、振り返り、次の学習をつなぐ。`
- **Japanese CTA:** `学習での使い方を見る`
- **English title:** `Students and study groups`
- **English line:** `Connect notes, assignments, schedules, reflection, and the next study plan.`
- **English CTA:** `See Genos for students`

---

# 8. Shared CTA and form recommendations

## 8.1 CTA by segment

| Segment | Primary CTA | Secondary CTA | Why |
|---|---|---|---|
| Research | Try the demo | Discuss a research pilot | Individual use and lab validation both matter |
| Teams | Try the demo | Discuss a workflow pilot | Revenue depends on a real recurring workflow |
| Projects | Try the demo | Discuss a project pilot | Product-led evaluation can coexist with founder-led sales |
| Students | Try Genos free | See the study workflow | Optimize activation and sharing before sales calls |

## 8.2 Segment-aware contact form fields

Add hidden or explicit fields:

- `segment`
- `page_path`
- `language`
- `utm_source`
- `utm_campaign`
- `intended_workflow`
- `team_size`
- `current_tools`
- `most_important_problem`
- `pilot_interest`

### Suggested “intended workflow” choices

**Research**

- Research notes and weekly review
- Experiment planning
- Lab task coordination
- R&D project history

**Teams**

- Operations meeting
- Sales review
- Hiring review
- Client delivery
- Marketing review
- Other recurring workflow

**Projects**

- Feature development
- Product launch
- Client project
- Agency delivery
- Project onboarding and catch-up

**Students**

- One course
- Thesis or research topic
- Study group
- Group assignment
- Exam preparation

## 8.3 Recommended mail subjects

- `[Genos Research Pilot]`
- `[Genos Team Workflow Pilot]`
- `[Genos Project Pilot]`
- `[Genos Student Feedback]`

---

# 9. Segment-aware onboarding after the landing page

A target-specific landing page loses much of its value if every visitor sees the same blank AI box after signup.

At minimum, pass the selected segment into onboarding and show relevant example prompts.

## 9.1 Research starter prompts

- What did we learn from the last experiment?
- What is still unresolved before the next run?
- Summarize this week’s research notes.
- Propose the tasks required for the next experiment.

## 9.2 Team starter prompts

- What did we decide in the last meeting?
- Which follow-ups are still open?
- What is blocking this week’s work?
- Turn this note into a task plan.

## 9.3 Project starter prompts

- What changed, and why?
- What is blocked, and by what?
- What is the current plan for this feature?
- Build a milestone and task plan from this discussion.

## 9.4 Student starter prompts

- What did I learn this week?
- What is due next?
- Summarize this note and list what I should review.
- Propose a study plan from my notes and deadlines.

These prompts can appear on the landing page immediately, even before the product empty-state implementation ships. After the in-product example-prompt feature is available, the landing page and onboarding should use the same source of copy.

---

# 10. Screenshot and visual principles

## 10.1 Use outcomes, not feature inventories

Each screenshot should answer one question:

- Research: `What did we learn, and what comes next?`
- Teams: `What was decided, and what remains open?`
- Projects: `What changed, why, and what is blocked?`
- Students: `What did I learn, and what should I review?`

## 10.2 Show source links clearly

The strongest shared proof is not a generic AI chat bubble. It is an answer where the visitor can see:

1. the question;
2. the concise answer;
3. links to the supporting note, task, thread, or project record;
4. the action proposal when relevant;
5. the approval step before a write.

## 10.3 Do not use fictional capability screenshots

Mock data is acceptable. Mock capability is not.

Do not visually imply:

- PDF or image questions;
- recurring reminders;
- automatic meeting preparation;
- chat replies;
- autonomous changes;
- undo;
- AI-created projects or folders;
- full Slack/Notion/Jira synchronization;

until those capabilities are available.

---

# 11. Recommended analytics events

Use one naming scheme across all pages.

```text
segment_lp_view
segment_lp_primary_cta_click
segment_lp_secondary_cta_click
segment_lp_example_prompt_click
segment_lp_current_capability_expand
segment_lp_roadmap_expand
segment_lp_faq_open
segment_lp_demo_started
segment_lp_signup_started
segment_lp_signup_completed
segment_lp_pilot_form_started
segment_lp_pilot_form_submitted
segment_onboarding_template_selected
segment_activation_completed
segment_invite_sent
```

Recommended properties:

```text
segment
language
route
utm_source
utm_campaign
cta_name
example_prompt
visitor_type
team_size
plan
```

The important comparison is not only which page receives the most traffic. Compare:

- demo start rate;
- signup completion;
- first connected work loop completed;
- source-link open rate;
- approved action rate;
- W1 and W4 retention;
- invitation rate;
- pilot request rate;
- actual payment.

---

# 12. Copy hierarchy for TypeScript integration

A reusable configuration can follow this conceptual shape:

```text
segmentPageCopy
  research
    ja
      meta
      nav
      hero
      socialProof
      problem
      workflow
      solution
      features
      context
      ai
      approvalTrust
      currentAndNext
      audience
      comparison
      cta
      faq
      footer
    en
      ...
  teams
    ...
  projects
    ...
  students
    ...
```

Recommended segment identifiers:

```text
research
teams
projects
students
```

Recommended routes:

```text
/for-research
/for-teams
/for-projects
/for-students
```

Optional campaign aliases:

```text
/for-labs        → /for-research
/for-business    → /for-teams
/for-startups    → /for-projects
/for-study       → /for-students
```

Do not maintain four independent React pages if the layout is the same. Use one `SegmentLandingPage` component and four content configurations so capability corrections, trust wording, pricing changes, and shared navigation remain consistent.

---

# 13. Launch order

The four pages do not need to launch simultaneously.

Recommended order:

1. **Research** — most distinct message and strongest test of the broader-than-tech thesis.
2. **Teams** — largest non-tech revenue hypothesis and strongest approval/trust story.
3. **Projects** — closest to the current product and easiest to demonstrate with existing assets.
4. **Students** — valuable growth experiment, but should follow with segment-aware onboarding and a course template.

An alternative is to launch Projects first because it requires the least product and screenshot adaptation. Strategically, however, Research and Teams produce more useful evidence about whether Genos can expand beyond its current technical framing.

---

# 14. Final public-copy checklist

Before publishing each page:

- [ ] The hero describes the visitor’s outcome, not Genos’s architecture.
- [ ] The work loop uses the segment’s own language.
- [ ] At least three example questions are visible above the final CTA.
- [ ] Every feature described is available today, or explicitly labeled as roadmap.
- [ ] “Approval before write” is visible, not buried in the FAQ.
- [ ] Source links are shown in copy and screenshots.
- [ ] The CTA matches the market role: pilot for revenue segments, free activation for students.
- [ ] The page does not imply full Slack/Notion/Jira integration or migration.
- [ ] Research and student pages do not imply PDF/image question support.
- [ ] No page promises reminders, chat replies, autonomous changes, edit-before-approve, or undo.
- [ ] Screenshots use actual shipped product surfaces.
- [ ] The contact form records the segment and intended workflow.
- [ ] Signup or onboarding preserves the segment and displays matching example prompts.
- [ ] Japanese and English copy express the same product boundary, not different promises.

---

# 15. Shared footer copy

### Japanese

- **Product line:** `仕事・研究・学習の経緯をつなぐAIワークスペース。`
- **Scope note:** `GenosはMVPとして公開中です。機能は継続的に改善しています。`

### English

- **Product line:** `An AI workspace that keeps the history of work, research, and learning connected.`
- **Scope note:** `Genos is live as an MVP and continues to improve through real user feedback.`

---

## Source basis

This copy was designed from:

- the current bilingual `LandingPage.tsx` structure and public wording;
- the verified Genos capability roadmap, including current read/write scope, approval-gated actions, current product limitations, and suggested roadmap order;
- the revised growth strategy defining Research, General Knowledge-Work Teams, Project/Startup Teams, and Students as the four initial market experiments.

The document intentionally separates current capability from roadmap capability so the marketing pages can remain compelling without making promises the product does not yet support.
