---
layout: prose
title: "Case Studies – Krishnaraj Venkatesan"
heading: "Case Studies"
tagline: "The systems I've architected and owned — the problem, the architecture, the numbers each one runs at, and what my actual role was."
description: "Long-form case studies on the AI platforms, distributed systems and billing infrastructure I have architected and owned."
permalink: /case-studies/
toc: true
toc_heading: "On this page"
mermaid: true
---

## 1. Aatra OS – Agent-Run Operating System

*Nov 2026 – present · Aatra, internal platform*

<div class="cs-summary">
  <div><span class="cs-summary__label">What it is</span><p>Aatra&#8217;s agent-run operating system: Ops, Agent and Brain, joined only by tools and events.</p></div>
  <div><span class="cs-summary__label">My role</span><p>Architect and lead builder; coordinated the parallel agent build.</p></div>
  <div><span class="cs-summary__label">Result</span><p>Live in two days, then 100+ modules and 85 MCP tools. No agent change applies without a person until that kind has earned it.</p></div>
</div>


### Problem

A two-founder company runs on mail, meetings, a CRM and the books, and the work falls between them. A commitment made in a thread becomes nobody's task; the context behind a deal lives in one founder's head; the same question gets answered twice. The obvious fix, "put an AI on the inbox", fails in a predictable way: an agent that can read untrusted mail *and* act on it is one well-crafted email away from doing something nobody asked for. The real problem was building something agents can do most of the work in **without ever being the last word**.

### Solution & Architecture

Three services in one TypeScript monorepo, sharing no tables. They talk only through **tools** (served over HTTP and MCP) and **ordered event feeds**, so any one of them can be replaced or opened to another agent without touching the others.

- **Ops** runs the work: tasks with actions and dependencies, drafts, approvals, comments, and synced copies of the systems of record (CRM, books, calendar). It is deterministic and transactional, and calls no model.
- **The Agent** thinks and proposes. A **reader** triages every input, a **worker** carries tasks forward, and a **reviewer** learns from corrections. Sessions run on **Claude Managed Agents** behind our own runtime interface, with all work as durable **DBOS** jobs.
- **The Brain** remembers. A fact ledger in one SQLite file: entities, bitemporal facts that each cite the episode and quote they came from, corrections, rules and skills, with hybrid search. It is replicated continuously to S3.

Every input (mail, calendar, meeting notes, a quick add) and every action (an approval, an edit, an undo) is an event, and every event reaches the Brain. That is what lets it learn from what people actually do, not from what they say they do.

```mermaid
flowchart TB
  SRC["Mail · calendar · meetings<br/>CRM · books"]
  OPS["<b>Ops</b><br/>tasks · drafts · policy gate<br/>no model calls"]
  AG["<b>Agent</b><br/>reader · worker · reviewer<br/>proposes only"]
  BR["<b>Brain</b><br/>facts with evidence<br/>rules · search"]
  P["<b>A person</b><br/>approves, edits or rejects"]
  MCP["Claude Code · any MCP client<br/>OAuth, member's own role"]

  SRC --> OPS
  OPS <-->|"events ↓ · proposals ↑"| AG
  OPS -->|"every event"| BR
  AG <-->|"search · facts"| BR
  OPS -->|"Needs you"| P
  MCP -->|"same tools"| OPS
```

### Agents propose; policy or a person disposes

Every agent write, whether a whole changeset or a single tool call, goes through **one gate**, so shadowing, approval and undo have exactly one path. Each kind of change sits on a **trust ladder** that an admin sets, recorded with who and when:

- **Never** — deleting or merging records, credentials, anything that moves money.
- **Recorded only** — what would have happened is logged, nothing changes.
- **Always ask** — a person accepts, edits or rejects it from one queue.
- **On its own, with undo** — earned only on evidence: the page suggests raising a kind after three agreeing human decisions in a row, and a person still makes the call.

Some kinds are **fixed and can't be raised**, from the UI or over MCP: mail to anyone outside the company and any change to the CRM are always drafts a person approves. Every accept and reject is training data: it feeds an **agreement report** per kind, which is the evidence an admin reads before granting more autonomy.

### Every action is a tool

**Every action a person can take in the UI is also an MCP tool** (85 today), served behind OAuth 2.1 and scoped to the signed-in member's own role. A founder's Claude Code works the same queue, with the same permissions and the same audit trail, as the founder does in the browser. A build-time **parity guard** fails any new UI command that ships without its tool, so the two surfaces can't drift apart.

### Scale & Impact

- **The first version went live in November; the December rebuild went from design to a 100+-module system in about three weeks**, with 3,000+ tests, built test-first by parallel Claude Code agents, with several releases a day at its peak.
- Built the way Aatra builds for clients: each agent works in its own git worktree with its own test database, and nothing merges until the full local gate passes.
- One **cost gate** is the only door to any model: an allowlist, per-day budget caps and a cost log, so a runaway loop costs a few dollars, not a few hundred.
- **Provider-neutral ports** for mail, calendar and the agent runtime, each with a conformance suite, so a vendor is one adapter, not a rewrite.

### Notable Challenge — inbound content is hostile

The reader has to read every inbound mail, and any mail can carry instructions. Telling the agent to ignore them doesn't hold: a prompt is a request, not a boundary.

The defence isn't a better prompt; it's **capability**:

- **The agent that reads mail can't reach the outside world.** It has no way to send an email, call a website or write to the CRM; its only tool is "suggest a change inside Aatra OS". Even if a mail tricks it, there is nothing it can send. And it can't create a draft for someone else to send, because each agent's allowed actions are a fixed list in code that no prompt can change.
- **Facts from untrusted sources start as *proposed*** and can never become rules.
- **Text a member's own AI client writes into a task is fenced like mail** when another agent reads it, because that client may be passing on something it read elsewhere.

The lesson: limit what a role *can do*, not what it's *told to do*. A successful prompt injection can then, at worst, produce a suggestion a person rejects.

### Role

- **Architect and lead builder**: the three-service design, the policy gate and trust ladder, the Brain's fact model, MCP parity and the security model.
- Ran the build as a coordinator of parallel agent lanes: module specs, reviews, merge order, releases and production checks.

---

## 2. Chargebee AI Platform & Backstage

*Apr 2025 – Dec 2026 · AI Platform team*

<div class="cs-summary">
  <div><span class="cs-summary__label">What it is</span><p>The shared runtime every AI feature at Chargebee runs on, plus Backstage to trace and evaluate every agent.</p></div>
  <div><span class="cs-summary__label">My role</span><p>Architect and builder of the platform, its agent primitives and Backstage.</p></div>
  <div><span class="cs-summary__label">Result</span><p>Six product teams build on it; the MCP server runs on 100+ live sites; its primitives now ship as arc, in early access.</p></div>
</div>


### Problem

AI features were being built ad hoc, each team wiring its own prompts, retrieval and tooling. Once Copilot moved past single-turn RAG into multi-agent execution, the harder problem stopped being *"can it answer?"* and became *"why did it answer that, and how do we know it got better?"* — unanswerable without per-step visibility into every agent run. And agents that could act needed to propose, wait for a person and be reviewed, not just chat.

### Solution & Architecture

- Built the **internal AI platform**: shared agent runtime, tool contracts, retrieval and model access.  
- Designed the **agent primitives** every agent is built from (below).  
- Built a **skill and agent registry**, so product teams register capabilities against the platform instead of forking Copilot.  
- Built **Backstage**, the control plane for **managing and evaluating AI interactions**:
  - **full interaction traces**: user query → each assistant turn → every agent invoked, with **per-step latency** captured end to end;
  - **evaluation over recorded real interactions**, so behaviour changes are measured rather than eyeballed.

### The primitives agents work with

A chat transcript is a poor unit of work: it can't be paused for days, reviewed field by field, or handed to a person. So the platform gives every agent the same small set of durable primitives, and every product team builds on those instead of inventing its own:

- **Tasks.** Every agent run is a persisted task that holds its state, its transcript and its outputs; sub-agents run as child tasks. A run advances as a chain of short jobs that park in a wait state, so it survives restarts and can wait minutes or days for a model, a tool, another agent or a person, then resume from the database. Agents also create and work **human task items**, with actions and dependencies, in Billing Desk.
- **Drafts.** Any write an agent wants to make, whether a tool call or an API call, can be held as a draft instead of executed: a proposed change with **revisions**, **per-field comments** and **citations** to the evidence behind it. A person reviews it and executes it, and the approved draft runs through the same single tool-execution path as everything else.
- **Execution policy per tool.** Each tool is set to run automatically, ask before running, or always draft. Merchants choose this per tool for their own custom agents.
- **Artifacts.** Structured, schema-validated working data that an agent builds on its task, with record types acting like tables. Every change streams to the UI as it happens, and post-change hooks can validate or react to it, so an agent produces a reviewable result rather than a wall of text.
- **Human in the loop as a first-class wait.** An approval, a form or a browser-side action is saved as a request with an expiry; the task parks until a person answers, then picks up exactly where it stopped. People can also **steer** a running agent mid-run without starting over.
- **Skills, triggers and schedules.** Instruction packs load on demand instead of bloating every prompt, and agents can start from an event (an inbound email, a Slack message) or on a schedule, not only from a chat.

These are what turned one assistant into a platform. A new agent is mostly configuration that composes them, and review, approval and audit come for free.

### From internal platform to external product

The platform stopped being internal-only. Chargebee's **MCP server** now exposes our toolsets to any MCP client — Claude, ChatGPT, Codex CLI — which meant solving the problems that come with being someone else's dependency:

- **OAuth 2.0 end to end**: client pre-registration for both tenant-specific and public MCP URLs, refresh tokens, per-agent client credential management, and a user-facing consent flow where people pick which agent/MCP server they're authorising and can revoke past consents.
- **Custom MCP servers**: merchants compose their own server from available toolsets, with per-tool argument controls (defaults, validation, hiding params) rather than all-or-nothing access.
- **Multi-tenant rate limiting** scoped by tenant × user/API/IP, consistent across CLI, desktop and web clients.
- **YAML-defined agents, servers and tools**, so a new agent no longer requires a service code change or deploy.
- **End-to-end MCP test suite** covering every toolset per server, positive and negative cases, run automatically against each newly published client.

### How adoption actually happened

An internal platform only becomes a platform when other teams choose it over building their own. We never had a mandate, so the approach was to make the alternative obviously more expensive:

- **We built the tooling first, not the pitch.** Backstage gave any team monitoring, stats, tracking and evaluation on day one — the unglamorous work every team would otherwise have redone badly and separately.
- **We made quality measurable, not arguable.** Every LLM and human interaction goes through review: **random human sampling plus an LLM judge**. That turned "is the agent any good?" from an opinion into a number, which is what a team needs before putting an agent in front of their customers.
- **We went first, on the hardest surface.** We built the Copilot orchestrator and the foundation agents — support, data lookup, knowledge base — against the billing app ourselves. The platform's abstractions were proven on real production load before anyone else was asked to trust them.
- **Then we demonstrated the cost.** Showing a team how quickly a new agent could be built *and evaluated* on the platform did the convincing. Adoption followed the demo, not a memo.

That sequence is why six product teams now build on it. The technical work bought the credibility; the tooling removed the excuse.

### Scale & Impact

- **Six product teams** — support, onboarding, billing, integrations, receivables and docs — ship their own skills **without going through my team**, which is what unblocked Copilot's coverage growth.  
- Agent work runs on its own job system at **over a million jobs a day**, kept apart from core billing so a slow model provider can never delay renewals.  
- **Published to the Claude marketplace**, and adoption has been entirely organic — no outbound push. It reached **90+ live sites within weeks of rollout**, growing 125% week over week, and runs on **100+ live sites** today.  
- Agent behaviour became **debuggable**: a slow or wrong answer resolves to a specific agent and step.

### Where it went: arc

The same primitives are the foundation of **[arc](https://witharc.ai/)**, Chargebee's "obsessively deliberate agents for finance operations", now in **early access**. arc names drafts, tasks, comments and citations as its agent primitives, so agents propose and people commit, every extracted field is traced to its source, and every proposal, decision and commit is logged. **Agent Studio**, where merchants build their own agents with orchestration, evals, tracing and tool access, sits on the same runtime. I'm on arc's core team and helped architect it.

### Notable Challenge — one URL, three regions

Marketplace listings accept a single MCP URL. We run separate US, EU and AU endpoints for data residency, so satisfying a single-URL registration without breaking regional isolation was a genuine constraint rather than a configuration detail.

The answer was to make the public URL a **global entry point that only decides where you belong**. A client connects to the one listed URL and signs in through OAuth; at sign-in we resolve which region the merchant's account lives in, and the token is issued for that region. From then on every tool call goes to the merchant's regional endpoint, so customer data is only ever served from its own region and never passes through another one.

The lesson: data residency belongs in the identity step, not the network layer. Once sign-in knows the region, one public URL and three isolated regions stop being in conflict.

### Role

- **Architect and builder** of the platform and its agent primitives, and of Backstage.  
- Set the agent/skill contract other teams build against.  
- On **arc's** core team; helped architect it.

---

## 3. Chargebee Copilot – Autonomous Agent System

*Nov 2024 – Dec 2026 · GA Feb 2025 · AI Platform team*

<div class="cs-summary">
  <div><span class="cs-summary__label">What it is</span><p>An autonomous agent-to-agent system that resolves billing support queries inside every Chargebee app.</p></div>
  <div><span class="cs-summary__label">My role</span><p>Tech lead of a 3-person team, owning it end to end.</p></div>
  <div><span class="cs-summary__label">Result</span><p>30% fewer tickets, 50% faster first response; resolves L2+ tickets on its own at ~5,000 queries a day.</p></div>
</div>


### Problem

Support teams were overwhelmed with repetitive billing queries, leading to high ticket inflow and delayed response times.

### Solution & Architecture

Copilot runs as an **autonomous, agent-to-agent (A2A)** system, with human approval on writes:

- The **main Copilot agent acts as an orchestrator**, routing work across specialised agents and holding the bar on answer quality and resolution — not just retrieval.  
- Specialised agents include a **data lookup agent**, a **knowledge base agent**, and a **support first-response agent** that works the first-response SLA on the support desk.  
- **Opened up as a platform**: Copilot was extended beyond a single module, and **every team can now contribute skills**, so coverage grows without my team as a bottleneck.  
- It resolves **L2+ queries automatically** — the tier that previously required human investigation.

In production, support has seen it independently handle cases such as **correcting an incorrect refund**, **troubleshooting invoice payments** by reading configuration and email logs, **customer spend analysis**, and attaching accept-quote links to quote emails. The refund case is a representative L2+ investigation: the kind of query that would otherwise have taken **several days** of human work.

### Where it started

The first version, GA in Feb 2025, was a single RAG pipeline: billing-domain retrieval over Pinecone, custom agents mapped to billing primitives (subscriptions, invoices, dunning), built on LangChain, LangGraph, Langfuse, Splunk and AWS. It worked, and it capped out where retrieval-only assistants cap out — it could answer, but it could not investigate. Getting past that ceiling is what forced the move to orchestration.

### Where it runs, and what it can do

- **Embedded across every Chargebee application** — billing, docs, RevRec, retention, growth — as a resizable sidebar, with conversation history available from the Copilot menu.
- **Permissions come from the user's own RBAC.** Copilot Skills were decoupled from MCP servers and merchant-managed role assignment was removed, so a skill can never exceed what the signed-in user is allowed to do.
- **File attachments** — images, PDF, CSV and XLSX — so agents get real context instead of pasted fragments.
- **Interactive UI components as tools**, letting the model ask structured multiple-choice questions rather than guessing intent, with human-in-the-loop approval for write actions.
- **Page context** from detail pages is passed to the agent and can be dismissed by the user.

### Operating it

Model upgrades are treated as measurable changes, not swaps. Moving GPT-5.2 → 5.4 was benchmarked and adopted for **faster responses through fewer unnecessary tool calls, better tool-selection accuracy and less verbosity**; the current generation runs GPT-5.5. Negative reviews are analysed systematically — conversations are tagged by originating application so each module team reviews only what's theirs, with a dashboard tracking review sentiment and response quality. Concrete fixes have come out of that loop: pagination exhaustion in the resource filter agent, parameter confusion between product-catalog identifiers, and database IDs leaking into tool responses.

Safety and correctness work has been part of the same effort — SSRF mitigation in the onboarding and knowledge-base toolsets, CSRF mitigation in the full-page onboarding agent, and card-number masking on submitted input.

### Scale & Impact

- **~5,000 queries/day**.  
- Latency: **10–30s per query**.  
- Reduced ticket inflow by **30%**; improved first-response time by **50%**.  
- Resolves **L2+ tickets end to end** — work that previously took days of human investigation.

### Role

- **Tech Lead**, 3-person team.  
- End-to-end ownership: infra, pipeline design, monitoring, rollout.  
- Collaborated with product/support teams to refine Copilot behaviour.

### Architecture Diagram

```mermaid
flowchart TB
  U["User · any Chargebee app"] --> ORCH
  ORCH["<b>Copilot orchestrator</b><br/>routes · judges sufficiency · holds the bar"]

  ORCH --> DL["Data lookup agent"]
  ORCH --> KB["Knowledge base agent"]
  ORCH --> FR["First-response agent"]

  DL --> RBAC
  KB --> RBAC
  FR --> RBAC
  RBAC["User RBAC gate — a skill can never<br/>exceed what the caller may do"]

  RBAC --> TOOLS["Toolsets · billing data · docs · catalog · events"]
  TOOLS -. results .-> ORCH
  ORCH -. "answer or resolution" .-> U

  SK["Skill registry · any team contributes"] -. registers .-> ORCH
  ORCH -. "per-step trace, latency, tokens" .-> BS[("Backstage")]
```

---

## 4. AI-First Accounts Receivable

*Apr 2026 – Dec 2026 · Billing Desk, which I owned*

<div class="cs-summary">
  <div><span class="cs-summary__label">What it is</span><p>Billing Desk, a new AI-first receivables product: dashboard, dunning automation and a collector queue.</p></div>
  <div><span class="cs-summary__label">My role</span><p>Led the architecture and delivery of the vertical, end to end.</p></div>
  <div><span class="cs-summary__label">Result</span><p>Dashboard live for all customers; dunning and the collector queue rolling out; the receivables agent ships in arc.</p></div>
</div>


### Problem

Receivables is still run out of queues and forms. Collectors chase invoices manually, dunning is a static schedule rather than a decision, customer replies get triaged by hand, and the context needed to act — what was promised, what's disputed, what's actually owed — is scattered across systems. It's a domain built for humans doing repetitive lookups, which is precisely the shape of work software should be absorbing.

### Solution & Architecture

**Receivables dashboard** — a 12-month position on outstanding, overdue and not-overdue balances, plus an aging report. Live for all customers. Metrics were originally served by RevenueStory APIs and are being migrated onto Billing Desk's own metrics APIs, so every receivables number resolves to one system rather than two.

**Dunning sequence automation** — built deliberately as a *generic workflow executor* rather than an email feature. The current implementation sends reminder sequences; the same engine takes other action types without redesign. The end-to-end path is: invoice created in Chargebee → event consumed by Billing Desk → local invoice projection updated → sequence run initialised from config → step executed → notification scheduled through the Chargebee notification service → email sent on the merchant's template.

Two decisions worth calling out:

- **Reused the existing Chargebee notification service** behind a thin Billing Desk wrapper, rather than building a parallel sending path — the templates, deliverability and merchant configuration were already solved.
- **A dedicated default SMTP account for receivables**, so receivables volume can't disturb existing email setup or counters.

Authoring is **draft-and-publish with auto-save**: sequences are configured iteratively and published when ready, not edited live.

### Collector Queue — the sync engine

The queue needs a fast, queryable local view of unpaid invoices and customers. Sync is deliberately layered, because any single mechanism eventually misses something:

- **Kafka events as the primary path** — near-real-time updates as invoices change.
- **A reconciliation job every two hours** to detect and repair anything the event path missed.
- **On-demand admin sync** for targeted correction.
- **Failed-entity tracking with automatic retries**, escalating to a notification once retries are exhausted — so failures surface rather than silently rot.
- **Bulk migration** to backfill all historical unpaid invoices into the queue.

```mermaid
flowchart TB
  CB["Chargebee invoices<br/>and customers"]

  CB -->|"Kafka events<br/>primary path, near real-time"| PROJ
  CB -->|"reconciliation sweep<br/>every 2h, catches misses"| PROJ
  CB -->|"on-demand admin sync<br/>targeted repair"| PROJ
  CB -->|"one-off bulk backfill<br/>historical unpaid invoices"| PROJ

  PROJ[("Collector Queue projection")]

  PROJ --> FAIL{"Entity synced?"}
  FAIL -->|no| RETRY["Failed-entity tracking<br/>automatic retries"]
  RETRY -->|"retries exhausted"| ALERT["Notify — failures surface,<br/>they don't rot silently"]
  RETRY -.->|retry| PROJ

  FAIL -->|yes| AGG["Precompute aggregates<br/>aging, outstanding"]
  AGG --> DAILY["Daily refresh job"]
  AGG --> LISTS["Customer + invoice lists<br/>no aggregation at request time"]
```

Aggregates (aging buckets, outstanding amounts) are **precomputed during sync** and refreshed by daily jobs, which keeps expensive aggregation off the request path for every list page.

### Notable Challenge — reply threading across email providers

Supporting a real inbox means mapping an inbound reply back to the message that caused it. The standard answer is the `Message-ID` header, which turned out not to be dependable here: it isn't stored today by SendGrid, isn't retrievable through generic SMTP, and behaves inconsistently across providers — including merchants' own custom SMTP. Chargebee's email system was built to *send* notifications, with replies going to the merchant's configured from-address, not to be an inbox.

So the threading model has to be **provider-agnostic** rather than relying on a header we can't guarantee. That, rather than the UI, is the real design problem in this area.

### Part of arc

The receivables work is one of the first agents in **[arc](https://witharc.ai/)**, now in early access. The **receivables agent** watches the inbox, surfaces promises to pay, triages every unpaid invoice, and drafts replies for the AR team to review, with the usage breakdown, payment history and signed terms in front of the reviewer. It runs on the platform's draft-and-approve primitives, so nothing goes to a customer without a person.

### Why this sits with me

It's the intersection of the two things I've spent the most time on: **deep AR and billing domain expertise** from years of NetSuite and ERP integration work, and the **agent platform** I built. The domain knowledge is what makes the automation correct; the platform is what makes it shippable.

### Role

- **Led the architecture and delivery** of the vertical, end to end.  
- Owned the sync engine, sequence framework, notification integration and metrics APIs.

---

## 5. Chargebee Jobs Framework – Distributed Job Processing

*Late 2021 – early 2022 · Core Platform team*

<div class="cs-summary">
  <div><span class="cs-summary__label">What it is</span><p>The DB-driven job framework Chargebee&#8217;s core billing runs on, with no Kafka or SQS in the path.</p></div>
  <div><span class="cs-summary__label">My role</span><p>Tech lead alongside the architect.</p></div>
  <div><span class="cs-summary__label">Result</span><p>40M+ jobs a day, average under 1.5s; later 40–60% less queue wait, and, in 2025 – 2026, a separate 1M+/day job system for agents.</p></div>
</div>


### Problem

Chargebee needed a **fault-tolerant async system** to run subscription renewals, invoicing, reporting, and integrations — at **tens of millions of jobs/day** scale.

### Solution & Architecture

- Built a **DB-driven distributed job framework** (no Kafka/SQS).  
- Components: **Job Picker**, **Executor**, **Throttler**, **Config Manager (Vinyas)**.  
- Job types: recurring, site-segmented, transactional, SLA-based, idempotent.  
- **Observability**: Splunk dashboards, CloudWatch metrics, SLA breach alerts.

### Scale & Impact

- **40M+ jobs/day**, and it is what Chargebee's **core billing modules** run on — subscriptions, invoicing, renewals, dunning.  
- **Avg exec < 1.5s**, 95% < 3s.  
- Multi-tenant isolation + fairness (throttling).

### Notable Incident

- **Duplicate execution SEV** due to race conditions.  
- Solved with a **two-step picking protocol**: atomic `scheduled→picked` in DB, then atomic `picked→started` before execution. Eliminated duplicates.

### Later: attacking queue wait, not execution time

Average execution time had never been the problem — jobs were fast once they started. The latency users actually felt was *waiting to be picked up*, and it was invisible, because total duration conflated the two. Splitting the measurement into **pick-up delay vs execution time vs total** made the real distribution legible for the first time, which mattered increasingly as LLM invocations and agent runtime loops began running as jobs.

With that visible, the fixes were targeted:

- **40–60% reduction in queue wait time**, with critical jobs brought down to **sub-second** pick-up.
- **Priority work isolated from internal work**, so background processing can't starve latency-sensitive jobs.
- **Every non-DB-backed task migrated onto the durable jobs framework**, so in-flight work survives deploys instead of being dropped.
- **Long-running job support** to power bulk operations and one-time migrations, with batching for large queries.
- **Read-replica routing** for internal read endpoints, taking load off the master.
- **Operational tooling**: a Superset dashboard for load across servers, plus admin actions to reschedule, cancel, flush and auto-delete jobs.

The general lesson: an aggregate metric that averages two different phenomena will hide the one that's hurting. The instrumentation change was worth more than any single optimisation that followed it.

### A second job system, deliberately kept separate (2025 – 2026)

When agent workloads arrived, the obvious move was to run them on the framework that already existed. We built a **separate job system for agent inference and interaction handling** instead — now **over a million jobs a day** — with the core billing framework left untouched.

The two workloads have almost nothing in common operationally. Billing jobs are short, predictable and revenue-critical: an invoice run that slips is a customer-visible failure. Agent jobs are long, latency-bound on an external model provider, and bursty in a way we don't control. Putting them in one pool means the slowest dependency in the system gets a vote on whether renewals go out on time.

Keeping them separate costs some duplicated infrastructure. What it buys is a blast radius: a model provider degrading, a runaway agent loop or a bad prompt deploy cannot contend with subscription billing for workers. For a system the business runs on, that trade is not close.

### Role

- **Tech Lead alongside Architect**.  
- Owned schema design, idempotency semantics, and contention resolution.  
- Partnered with SREs for scaling/sharding strategy and monitoring.

### Architecture Diagram

```mermaid
flowchart LR
  subgraph PICK["Two-step atomic pick — the fix for duplicate execution"]
    direction LR
    S(["scheduled"]) -->|"atomic CAS #1"| P(["picked"])
    P -->|"atomic CAS #2"| R(["started"])
  end

  DB[("sch_jobs")] --> PICK
  PICK --> EX["Executor pools"]
  THR["Throttler<br/>per-tenant fairness"] -.->|admits| EX
  CFG["Config manager"] -.-> THR
  EX --> AUD[("sch_jobs_audit")]
  EX -.-> OBS["Splunk · CloudWatch · Superset"]
```

The measurement split that mattered later — total duration hid the half that was actually hurting:

```mermaid
flowchart LR
  A(["Job scheduled"]) -->|"queue wait<br/>cut 40–60%"| B(["Picked up"])
  B -->|"execution &lt; 1.5s avg"| C(["Complete"])
```

---

## 6. Catalyst Sync Framework – Unified Integration Platform

*2020 · Integrations team*

<div class="cs-summary">
  <div><span class="cs-summary__label">What it is</span><p>A config-driven integration engine: the sync is written once, and each connector supplies only what is unique to it.</p></div>
  <div><span class="cs-summary__label">My role</span><p>Core contributor and tech lead.</p></div>
  <div><span class="cs-summary__label">Result</span><p>~10 connectors on one engine, 80% less effort per new connector, 90k records a minute.</p></div>
</div>


### Problem

Every integration — NetSuite, QuickBooks, HubSpot, Intercom — had been built as its own codebase. Each one re-solved the same problems in a slightly different way: scheduling, batching, field mapping, retry semantics, failure visibility. The per-connector cost was high, but the real damage was compounding: a fix to retry logic in one connector didn't reach the other nine, so reliability varied by which integration a merchant happened to use, and every new connector added a maintenance surface rather than reusing one.

### Solution & Architecture

The bet was that the *differences* between connectors are narrower than they look. Auth, endpoints, field names and rate limits vary; scheduling, batching, checkpointing, retry and reconciliation do not. So Catalyst separates the two: the engine is written once, and each connector supplies only what is genuinely specific to it.

- **Config-driven sync framework** — integrations are defined in **JSON** rather than code, so adding a connector means describing a mapping, not writing a pipeline.
- **Pluggable pipeline engine** on **Apache Camel + Java**, providing scheduling, parallelism and batching to every connector uniformly.
- **A connector contract** covering auth, schema and rate limits — the only surface a new integration has to implement.
- **Isolated integration servers and schema**, sharded so one noisy tenant or one slow third-party API cannot degrade the rest.
- **Fault tolerance built into the engine, not the connector**: checkpointing, retries and DLQs, so reliability improvements land everywhere at once.
- **Operational visibility** through Splunk dashboards, starvation reports and SLA dashboards.

The 80% figure is a direct consequence of that split: the engine work is amortised across every connector, so the marginal integration costs roughly what its genuinely unique parts cost — and nothing more.

### Scale & Impact

- Unified **~10 integrations** onto Catalyst.  
- **90k records/min throughput** (well above API limits).  
- Reduced new integration dev effort by **80%**.

### Notable Challenge — config at the wrong altitude

NetSuite tax sync failed intermittently, and only for some merchants. The cause was that SuiteTax provider configuration was modelled at the **integration** level when it is genuinely a **tenant** property — two merchants on the same connector can run different tax providers. Moving that config from integration-level to tenant-level fixed it.

The interesting part is the class of bug rather than the instance: in a config-driven framework, most defects aren't logic errors, they're settings modelled at the wrong altitude. Getting the ownership boundary of a config value right is the design work.

### Role

- **Core Contributor & Tech Lead**.  
- Architected pipeline, config-driven model, monitoring.  
- Owned accounting integrations (NetSuite, Xero, QuickBooks).  
- Collaborated with SREs on sharding + operational SLAs.

### Architecture Diagram

```mermaid
flowchart TB
  CB["Chargebee<br/>source of truth"] --> ENG

  subgraph ENG["Catalyst sync engine — written once"]
    direction TB
    SCHED["Scheduler + batching"] --> MAP["Field mapping<br/>from JSON config"]
    MAP --> RETRY["Retry, DLQ, reconciliation"]
  end

  ENG --> CONTRACT["<b>Connector contract</b><br/>auth · schema · rate limits"]

  CONTRACT --> NS["NetSuite"]
  CONTRACT --> QB["QuickBooks"]
  CONTRACT --> ZH["ZohoCRM"]
  CONTRACT --> HS["HubSpot"]
  CONTRACT --> NEW["+ new connector<br/>config, not a codebase"]

  ENG -.-> OBS["Splunk dashboards"]
```

---

## 7. Revmonk – Startup (Lead Intelligence Platform)

<div class="cs-summary">
  <div><span class="cs-summary__label">What it is</span><p>A real-time lead intelligence and outreach platform for sales teams.</p></div>
  <div><span class="cs-summary__label">My role</span><p>Co-founder and sole engineer.</p></div>
  <div><span class="cs-summary__label">Result</span><p>50+ trial users and 2 paying customers; sunset on operating cost.</p></div>
</div>

### Problem

Sales teams lacked **real-time lead intelligence**. Existing tools required manual enrichment and lacked automated outreach.

### Solution & Architecture

- Co-founded and built **Revmonk from scratch**.  
- **Tracking Layer**: ~10k–50k events/tenant/day.  
- **Queueing**: Redis + SQS, retries with backoff, DLQ for failures.  
- **Enrichment**: Clearbit, LinkedIn APIs with caching in Postgres + Redis.  
- **Outreach Automation**: SendGrid workflows, >95% deliverability.  
- **Frontend**: React + Next.js dashboard for sales teams.

### Scale & Impact

- **50+ trial users**, **2 paying customers**.  
- Pipeline processed **hundreds of thousands of events/day**.  
- Event → Outreach trigger in **seconds**.

### Notable Challenges

- API cost → solved with caching + tiered enrichment.  
- Deliverability issues → fixed with DKIM/SPF, warmed IPs, personalization.

### Role & Ownership

- **Co-Founder & Sole Engineer (with 1 intern)**.  
- Owned end-to-end stack: backend, frontend, infra, outreach.  
- Took part in **customer calls, demos, onboarding**.  
- Partnered with co-founder (sales/marketing).  

### Why we shut it down

We had a working product and paying customers, and stopped anyway. The reason was simple and unglamorous: **operational cost.** Running the tracking, enrichment and outreach pipeline cost more than the business was bringing in, and engineering could only narrow the gap — caching and tiered enrichment trimmed the bill without changing the conclusion.

Deciding to stop while revenue was still coming in was harder than building the product had been.
