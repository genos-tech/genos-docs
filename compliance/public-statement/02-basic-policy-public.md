# Public 情報セキュリティ基本方針 / Information security basic policy (wording approved by Ken and counsel on 2026-11-24)

> **Wording approved by Ken and counsel on 2026-11-24.** Written 2026-11-24
> (MIP-2284). Index: [`README.md`](README.md).

**What this is.** The text IPA's SECURITY ACTION ★★ needs published on the
company's own site (<https://www.ipa.go.jp/security/security-action/twostar/>,
read 2026-11-24). It follows IPA's appendix-2 sample, 付録2 「情報セキュリティ
基本方針（サンプル）」 (中小企業の情報セキュリティ対策ガイドライン 第4.0版): the same
five articles, in the same order, adapted to what is true for Genos: **one
operator plus AI agents**, no employees. Where the sample says 従業員 or 組織,
the text below says what actually exists, and each article's source is the
internal policy named in the right-hand column. The internal policies stay
internal ([`../README.md`](../README.md)); this page promises less than they do.

**Where it is published.** A section "Information security basic policy" on the
existing `/security` page (`https://genosai.dev/security#policy`), added by the
draft genos-frontend PR. The wording below and the page copy are the same text;
change both together.

**制定日 (date established).** 2026-11-24, the day Ken and counsel approved the policy.
The sample also has a company name and a representative: Genos is run by a sole
proprietor, and the page does not name the operator, so the text says "the
operator of Genos" / 「Genos の運営者」; the legal notice page (`/legal`) carries
the name. If counsel wants the name on the policy, add it there.

## Japanese

> **情報セキュリティ基本方針**
>
> Genos の運営者（以下、当社）は、お客様からお預かりした情報資産（メッセージ、タスク、ノート、ファイル、AI の利用履歴、個人情報）を事故・災害・犯罪などの脅威から守り、お客様ならびに社会の信頼に応えるべく、以下の方針に基づき情報セキュリティに取り組みます。
>
> **1. 経営者の責任**
> 当社は、運営者の主導で、組織的かつ継続的に情報セキュリティの改善・向上に努めます。方針の承認、事故対応の判断、本番環境への変更の最終承認は、運営者が行います。
>
> **2. 体制の整備**
> 当社は、運営者が責任者となり、AI のコーディング・運用エージェントの支援を受けて運営しています。情報セキュリティ対策は社内の規程として文書に定めています。サービスの変更は、レビューと自動チェックを通してから反映します。エージェントは運営者が与えた指示の範囲で動くよう運用し、本番環境への書き込みには運営者の承認を必要とします。
>
> **3. 取組み**
> 運営者は、情報セキュリティのために必要とされる知識と技術を習得し続けます。社内の規程は少なくとも年に 1 回、また重大な事故や委託先の変更のあとに見直します。
>
> **4. 法令及び契約上の要求事項の遵守**
> 当社は、情報セキュリティに関わる法令、規制、規範、契約上の義務を遵守するとともに、お客様の期待に応えます。
>
> **5. 違反及び事故への対応**
> 当社は、情報セキュリティに関わる法令違反、契約違反及び事故が発生した場合には、手順に従って適切に対処し、必要に応じて影響を受けるお客様にお知らせし、再発防止に努めます。
>
> 制定日：2026年11月24日

## English

> **Information security basic policy**
>
> The operator of Genos (the company) protects the information assets that customers entrust to it (messages, tasks, notes, files, AI history and personal data) from accidents, disasters and crime, and works under the policy below to keep the trust of its customers and of society.
>
> **1. Responsibility of the owner.** The company works on a continual, organised basis to improve information security, led by its operator. The operator approves this policy, decides how to respond to an incident, and gives the final approval for every change to the production environment.
>
> **2. Organisation.** The operator is the person responsible, and runs Genos with the help of AI coding and operations agents. Security measures are written down as internal rules. Changes to the service go through review and automated checks before release. Agents are run within the operator's instructions, and writes to production need the operator's approval.
>
> **3. Practice.** The operator keeps learning the knowledge and skills that information security requires. The internal rules are reviewed at least once a year, and after a serious incident or a change of supplier.
>
> **4. Legal and contractual requirements.** The company complies with the laws, regulations, norms and contractual obligations on information security, and meets its customers' expectations.
>
> **5. Violations and incidents.** If a violation of law or contract, or an incident, occurs, the company handles it by procedure, informs the customers affected where appropriate, and works to prevent it from happening again.
>
> Established: 24 November 2026

## Where each statement comes from

| Statement | Internal source | Status today |
| --- | --- | --- |
| Operator approves policy, decides incident response, final approval of production changes | [P01 §2](../01-information-security-policy.md), [P03 §1](../03-change-management-and-secure-development.md), [P12](../12-incident-response.md) | Draft policies (MIP-2274) |
| One operator, supported by AI agents | [README](../README.md) "The company and the scope" | True today |
| Rules written down; changes reviewed and checked before release (worded "go through review and automated checks", not "every change", because of the open items) | [P03 §2 to §3](../03-change-management-and-secure-development.md); required checks recorded in [ASSET_INVENTORY §4](../../operations/ASSET_INVENTORY.md). Open items on repository rules are tracked in Genos (MIP-2272); compensating controls in [P01 §5](../01-information-security-policy.md) | True for every code and docs repo since 2026-12-25 (genos-platform and genos-docs require the secret scan only) |
| Agents are run within the operator's instructions; production writes need the operator's approval (worded as a practice, not as a technical guarantee) | [P03 §4](../03-change-management-and-secure-development.md), [P13 §3](../13-acceptable-use.md). Enforced by briefs, permission modes and review (P13 §5) | True as practice |
| Review at least yearly, and after an incident or a supplier change | [README review cycle](../README.md) | A commitment; first review due 2027-11-24 |
| Compliance with laws and contracts | [P01 §7](../01-information-security-policy.md); legal drafts in [`../../legal/`](../../legal/) with counsel | The sample's own sentence; counsel to review |
| Handle incidents by procedure, tell affected customers where appropriate | [INCIDENT_RESPONSE](../../operations/INCIDENT_RESPONSE.md), [P12 §6](../12-incident-response.md). "Where appropriate" is deliberate: a breach-notice duty is counsel's question (Q-DISCLOSE) | Runbook exists; exercise tracked in Genos (MIP-2262) |

## Questions for counsel

1. Article 4 is IPA's sample sentence. Is "遵守します" acceptable as a public
   promise for a sole proprietor, or should it read "遵守に努めます"?
2. Article 5 promises to inform affected customers "where appropriate". Does
   counsel want a stronger or a weaker sentence before Q-DISCLOSE is decided?
3. Should the operator's name appear on the policy page itself?
