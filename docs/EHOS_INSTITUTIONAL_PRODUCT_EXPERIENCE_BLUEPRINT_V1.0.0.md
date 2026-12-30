# EHOS Institutional Product & Experience Blueprint

**Document ID:** EHOS-PRODUCT-EXPERIENCE-001  
**Version:** 1.0.0  
**Issued:** 30 December 2026  
**Institution:** Exodus Holdings Group  
**System:** Exodus Holdings Operating System (EHOS)  
**Product authority:** Founder-directed  
**Engineering executor:** Claude  
**Institutional Chief of Staff identity:** THANOS  
**Independent technical reviewer:** ChatGPT  
**Technology budget:** R0 unless a specific exception is expressly approved  
**Status:** Target-state product specification; implementation and release remain subject to repository, security and evidence reconciliation.

---

## 1. Executive product definition

EHOS is the governed institutional operating system for Exodus Holdings Group. It is the Group's command, intelligence, execution, commercial operations, governance, assurance and institutional-memory control plane.

EHOS must connect the complete institutional work cycle:

**FOUNDER DIRECTIVE → THANOS / CHIEF OF STAFF → SPECIALIST DEPARTMENTS → GOVERNED WORK PACKAGES → HUMAN-AUTHORISED EXECUTION → INDEPENDENT VERIFICATION → FOUNDER DECISION → INSTITUTIONAL MEMORY.**

The product is not:
- A chatbot with a decorative dashboard.
- A static collection of department pages.
- An agent directory that implies configured roles are active workers.
- A financial ledger, bank, legal authority or autonomous decision-maker.
- A set of disconnected CRUD screens.
- A mockup that substitutes invented metrics for live evidence.

It is a persistent, auditable management and execution system. Every important screen must help an authorised person understand the current state, decide what matters, act within authority, and prove what happened.

The existing EHOS application is the production candidate. Preserve it and advance it incrementally. This blueprint defines the intended destination; it does not certify that any target capability already exists.

## 2. Institutional operating model

### 2.1 Authority and runtime separation

| Actor | Institutional function | Boundary |
|---|---|---|
| Founder | Principal decision-maker and holder of reserved authority | Approves reserved matters and material production, financial, legal, security and ownership changes |
| THANOS | Persistent EHOS Chief of Staff identity | Frames directives, researches, coordinates specialists, manages dependencies, synthesises evidence and presents decisions; no self-granted authority |
| Claude | Primary engineering executor | Implements approved repository/platform work; is not the THANOS runtime identity |
| ChatGPT | Independent technical reviewer and reconciliation partner | Challenges architecture, security, evidence and claims; does not replace Founder authority |
| Specialist roles | Bounded functional capabilities | Work only within assigned entity, role, task, data and approval boundaries |
| Model providers | Replaceable reasoning services | Supply capability, never institutional authority, system-of-record truth or permission decisions |

The long-term architecture may support interchangeable commercial and open-weight/free models, text and voice interfaces, and a governed model gateway. Provider availability, quota, cost, data handling and approval must be checked before use. No paid provider, automatic paid fallback or autonomous execution is authorised by this blueprint.

### 2.2 Entity model

The initial operating portfolio is:
- Exodus Holdings — Group parent and central governance.
- AION — credit and financial-services venture, subject to applicable legal and regulatory controls.
- AURA — commerce, fulfilment and logistics venture.
- PHUNGA — product and fragrance venture.

Keep entity records, finances, liabilities, permissions, work queues and performance attribution distinct. Group-level reporting may consolidate only from traceable entity records and must preserve the underlying entity scope. Do not invent entities, balances, revenue, loan-book values, inventory, customers or operating activity.

### 2.3 Two different structures: environments and departments

EHOS has **16 target user environments** and a **15-department functional operating taxonomy**. These are different layers:

- An **environment/workspace** is a user-facing destination in the product navigation, organised around an institutional outcome and workflow.
- A **department** is a functional operating mandate with defined standard work, interfaces, outcomes and indicators.
- A **specialist role** is a bounded capability assigned to an entity and used to perform specific work.
- A **task/work package** is a governed unit of execution with one accountable owner, acceptance criteria, dependencies and evidence.

Do not create a database department, role, permission or task field merely because a workspace exists. Do not equate the 16 environments with 16 autonomous departments or 16 agents.

## 3. Target information architecture — 16 environments

These are the intended destinations. Their presence in this specification is not evidence that they are implemented. Build them by completing connected vertical workflows, not by creating empty pages.

| # | Environment | Institutional purpose and required capability |
|---:|---|---|
| 1 | **Executive Overview** | The Founder’s decision cockpit. Show verified group and entity posture, material exceptions, work awaiting decision, approved plans, project delivery, risk exposure, control posture and recent auditable activity. Every metric must show scope, source and freshness. |
| 2 | **THANOS Command** | The governed executive interface. Receive founder directives; clarify outcome, entity, constraints and decision required; research before planning; create cross-functional work graphs; propose assignments and dependencies; reconcile specialist outputs; present decision briefs and escalation. A recorded directive is not completed work. |
| 3 | **Capital & Treasury** | Decision support for cash position, liquidity, obligations, reserves, capital sources and uses, venture allocations, commitments, exposure and scenario analysis. Separate unrestricted operating float, continuity reserve, strategic capital and protected obligations. Read-only and proposal-only until separately authorised transaction controls exist. |
| 4 | **Portfolio & Ventures** | Group and entity portfolio management for Exodus Holdings, AION, AURA and PHUNGA. Show each venture’s mandate, ownership, approved plans, performance, risks, dependencies and evidence. Preserve entity-level financial and operational separation. |
| 5 | **Commercial** | Commercial pipeline and revenue operations: offerings, customer/prospect records where authorised, proposals, pricing, contracts, orders, fulfilment commitments, receivables and commercial performance. Customer communications and commercial commitments remain human-approved. |
| 6 | **Operations & Supply Chain** | End-to-end process and physical-operation visibility: SOPs, queues, suppliers, procurement, inventory, production/fulfilment, logistics, service levels, exceptions, returns and recovery. A software status must not be treated as proof of a physical event without source evidence. |
| 7 | **Workforce & EIES** | Workforce and capability coordination: role assignments, authorised personnel, capacity, work allocation, availability, onboarding, learning, procedures, handovers and performance evidence. EIES remains the user's named environment; do not invent an acronym expansion or introduce intrusive employee surveillance. |
| 8 | **Projects & Execution** | Portfolio of approved projects, milestones, accountable owners, budgets/constraints, dependencies, deliverables, risks, decisions, change requests and acceptance evidence. Distinguish planned, in-progress, blocked, accepted and completed work. |
| 9 | **Intelligence Lab** | Research and analytical workspace for market, competitor, customer, technology, policy and strategic intelligence. Maintain source provenance, dates, confidence/limitations, competing hypotheses, scenarios, calculations and decision relevance. |
| 10 | **Governance & Secretariat** | Corporate governance and formal decision administration: board/committee packs, agendas, minutes, resolutions, delegated authority, approvals, policy registers, conflicts, action tracking and decision history. Never imply a resolution or legal approval exists without its authoritative record. |
| 11 | **Risk & Assurance** | Enterprise risk register, control library, assurance plans, findings, incidents, evidence, independent review, remediation owners, due dates and closure validation. Preserve residual risk and reviewer independence. |
| 12 | **Security** | Identity and access posture, MFA, privileged roles, secrets-handling controls, vulnerability findings, security events, incident response, kill switches, audit integrity and security review. Expose sensitive detail only to authorised roles. |
| 13 | **Legal & Compliance** | Legal-entity and obligation registers, regulatory applicability, compliance controls, complaints/disputes, filing obligations, contract/legal review status and regulatory correspondence. Cite current primary law and regulator sources; EHOS does not replace qualified legal advice. |
| 14 | **Continuity & Legacy** | Business continuity, backup and restore evidence, disaster recovery, dependency/failure-domain mapping, retention, archival, succession and recovery procedures. RPO/RTO are proposed only after business-impact analysis and Founder approval. |
| 15 | **Institutional Memory** | Trusted organisational knowledge: approved decisions, policies, SOPs, research, lessons, precedents, source provenance, effective dates, owners, supersession and revision history. Distinguish approved institutional knowledge from drafts and model-generated suggestions. |
| 16 | **Integrations & Model Control** | Register of connected systems, model/provider options, tool permissions, data classifications, quotas, health, cost exposure, authentication, failure modes, pause states and audit records. Integrations and AI execution remain disabled by default unless separately approved and tested. |

### 3.1 Workspace page contract

Every implemented environment must have:
1. A one-sentence mission and clear owner.
2. A concise current-state summary with evidence-backed status.
3. The primary work queue or decision object for that environment.
4. The relevant records and drill-down path.
5. Clear actions available to the current user, with disabled/blocked reasons.
6. Source, entity scope, timestamp and freshness for material data.
7. Related tasks, dependencies, approvals, evidence and audit history.
8. Explicit loading, empty, stale, unavailable, degraded, blocked and error states.
9. A link to the next responsible environment or workflow step.
10. Android-first responsive behaviour and accessible interaction.

An environment is not complete because a route or navigation label exists. It is complete only when its data, permissions, workflow, audit, evidence, error handling and tests are connected.

## 4. Functional department model — 15 departments

The following mandates define the institutional function. The specialist operating standard and its versioned machine-readable registry should carry the detailed role playbooks, acceptance checks and collaboration routines. Reconcile the candidate standard in PR #1 before treating its registry as an approved source of truth.

| # | Functional department | Mandate | Standard work and expected outputs |
|---:|---|---|---|
| 1 | **Operations & Workflow** | Design and improve how approved work moves through people, processes, controls, queues and service outcomes. | Current/future-state maps; accountable owners and handoffs; bottleneck, rework and capacity analysis; SOPs, exception paths and recovery procedures. |
| 2 | **Technology & Application Operations** | Maintain controlled applications and configuration with least privilege, recoverability and traceable change. | Configuration inventory; identity/access review; compatibility and change-impact analysis; test, rollback and support plans. |
| 3 | **Data Governance & Integrity** | Protect the quality, lineage, consistency and fitness of enterprise records and evidence. | Source/lineage checks; completeness and consistency tests; reconciliation and exception reporting; version and integrity preservation. |
| 4 | **Legal, Conduct & Compliance Challenge** | Identify and challenge legal, privacy, consumer, conduct and governance obligations using current primary sources. | Regulatory-perimeter mapping; primary-source verification; obligation-to-control mapping; adversarial review and HOLD/REVISE/escalation advice. |
| 5 | **Risk & Internal Controls** | Identify threats to objectives and design proportionate, testable controls with explicit residual-risk ownership. | Risk statements and ratings; control design; pre-mortems and scenarios; control tests and remediation tracking. |
| 6 | **Finance & Management Information** | Produce reliable, traceable financial analysis without executing financial decisions or transactions. | Source reconciliation; cash-flow and unit-economics analysis; variance/ageing analysis; scenario modelling and management reports. |
| 7 | **Customer Experience & Support** | Design accurate, respectful and accessible customer responses and escalation routes under approved policy. | Issue triage; policy/evidence validation; response drafts; complaint and service-learning analysis. |
| 8 | **Collections & Customer Operations** | Support accurate and fair account administration, payment allocation, arrears analysis and dispute routing. | Balance/payment reconciliation; ageing analysis; dispute/hardship routing; conduct and exception monitoring. |
| 9 | **Technology Assurance & Security** | Independently challenge technology through threat modelling, reproducible tests and release evidence. | Threat models; positive/negative test cases; regression/reliability testing; defect evidence and release blockers. |
| 10 | **Product & Service Design** | Translate evidenced user needs and business outcomes into testable requirements, service journeys and staged improvements. | Problem discovery; user journeys/service blueprints; requirements traceability; usability, accessibility and acceptance testing. |
| 11 | **Regulatory Intelligence & Horizon Scanning** | Detect regulatory/standards changes, verify status and effective dates, and map impacts for human review. | Official-source monitoring; publication/effective-date separation; version comparison; affected-process/control mapping. |
| 12 | **Independent Assurance & Audit** | Evaluate control design and operating effectiveness independently where scope, evidence and reviewer independence permit. | Audit scope/criteria; risk-based sampling; evidence reperformance; findings and remediation validation. |
| 13 | **Strategy, Capital & Intelligence** | Produce evidence-led commercial and strategic intelligence, options, market analysis and management decision support. | Market/competitor mapping; scenarios and sensitivity analysis; capital efficiency/opportunity cost; executive decision briefs. |
| 14 | **Knowledge & Procedures** | Maintain trusted, approved and version-controlled knowledge, policies, SOPs and organisational learning. | Source/owner validation; document lifecycle/versioning; procedure authoring; lessons learned and review scheduling. |
| 15 | **Group Executive Office** | Coordinate the Founder’s portfolio agenda, research, specialist assignments, dependencies, synthesis and institutional learning. | Directive framing; research-first planning; cross-functional task graph; risk/dissent/decision synthesis; capability-gap proposals and follow-up. |

### 4.1 Department performance indicators

Use indicators that can be calculated from authoritative records. Examples include:
- Operations: cycle time, blocked-time share, handoff delay, rework rate and overdue SOP reviews.
- Technology Operations: change success/failure, rollback frequency, configuration drift and access-review completion.
- Data Governance: unresolved reconciliation exceptions, provenance coverage, duplicate rate and evidence completeness.
- Legal & Compliance: obligations with verified sources, overdue control actions, unresolved applicability decisions and review currency.
- Risk & Controls: overdue high-risk remediation, control-test pass/fail, residual-risk age and repeat findings.
- Finance: reconciled-source coverage, reporting latency, unexplained variance and forecast-to-actual variance.
- Customer Experience: first-response time, resolution time, complaint recurrence and quality-review outcomes.
- Customer Operations: unreconciled balances, aged disputes, payment-allocation exceptions and fair-process review completion.
- Technology Assurance: defect escape rate, regression coverage, unresolved critical findings and release-evidence completeness.
- Product & Service Design: acceptance-criteria coverage, usability findings, accessibility defects and adoption against a defined baseline.
- Regulatory Intelligence: source currency, verified change-to-impact time and overdue impact assessments.
- Independent Assurance: evidence reperformance coverage, repeat findings and validated closure rate.
- Strategy & Intelligence: decision briefs with primary-source support, scenario coverage and assumptions explicitly tested.
- Knowledge & Procedures: current approved SOP coverage, overdue reviews, provenance completeness and repeat-issue reduction.
- Group Executive Office: directive-to-plan latency, dependency-blocked work, decision ageing and accepted outcome rate.

These are metric definitions, not performance claims or pre-set targets. Establish baselines, denominators, ownership and approved thresholds before displaying percentages or RAG status.

### 4.2 Specialist-to-department mapping

The 15 configured role definitions in the existing candidate operating standard map to these 15 departments: Operations & Workflow; Application Administration; Document & Data Integrity; Compliance Red-Team; Risk & Internal Controls; Finance Records; Customer Support; Collections Administration; Technology & Security QA; Product & Process Design; Regulatory Monitoring; Independent Audit; Reporting & Intelligence; Knowledge & Procedures Manager; and Chief of Staff.

The database's entity-to-role assignment register remains authoritative for whether a role can be assigned to a given venture. A profile does not create an assignment, active worker, permission or autonomous agent.

## 5. Core workflows that connect the environments

### 5.1 Founder directive to institutional result

1. Founder submits a directive through the authenticated command workspace.
2. THANOS frames the outcome, entity, scope, constraints, decision required and unknowns.
3. THANOS researches material unknowns using primary sources and live authorised records before planning.
4. THANOS classifies work as single-department or cross-functional.
5. It proposes bounded work packages, one accountable owner per package, contributors/reviewers, acceptance criteria and explicit dependencies.
6. Founder reviews and approves the plan where required.
7. Work is executed only through the currently authorised operating lane.
8. Deliverables and source evidence are submitted; independent verification occurs where required.
9. THANOS reconciles the outputs and dissent, then presents a decision brief.
10. Founder accepts, revises, rejects or holds the result.
11. Approved knowledge and lessons are versioned into Institutional Memory.

A recorded directive, generated plan, created task, manual run or model response is not proof of a completed institutional outcome.

### 5.2 Venture operating workflows

**AION:** product and regulatory perimeter → affordability/eligibility and pricing review → approval → disbursement controls → servicing and payment allocation → arrears/collections and complaints → reconciled management information → independent review. Credit decisions, lending, customer communications and movement of funds require approved legal, policy and transaction controls.

**AURA:** catalogue and offer → customer order → payment confirmation → inventory allocation → fulfilment/dispatch → delivery evidence → returns/refunds/disputes → supplier settlement and margin reconciliation. An integration is not live merely because a connector or screen exists.

**PHUNGA:** product brief → formulation/material sourcing → supplier and batch records → production → quality checks → labelling/packaging → inventory/rotation → sales/fulfilment → incident/recall process. Physical production and quality release require competent human evidence; software status alone is insufficient.

**Group Treasury:** source-backed balances and obligations → liquidity and reserve analysis → scenario and capital-allocation proposal → authorised decision → separately controlled execution by approved systems/persons → reconciliation and independent evidence. EHOS must not become an unapproved payment rail or accounting system.

### 5.3 Cross-environment handoff contract

Every handoff must carry: originating directive/task ID; entity and scope; accountable owner; source inputs; work completed; evidence and provenance; method; assumptions; unresolved questions; risk; dependency state; acceptance criteria; requested next action; and approval status.

## 6. Visual design direction

### 6.1 Brand character

The interface should feel like a serious private institutional command environment: composed, precise, quiet, confident and highly legible. Sophistication comes from proportion, hierarchy, typography, spacing, consistency and information quality—not decoration.

Canonical direction:
- Obsidian canvas: **#0B0D10**.
- Ivory primary text/surface: **#F4F1EA**.
- Champagne institutional accent: **#C8A96E**.
- Emerald: verified positive state only.
- Amber: attention, pending or caution.
- Red: material failure, restriction or risk.
- Restrained neutral greys for secondary text, dividers and metadata.

Use semantic tokens and verify actual contrast for every rendered state. The palette is a brand direction, not permission to sacrifice accessibility. Exact semantic shades must be selected and tested against WCAG 2.2 AA requirements.

### 6.2 Composition and components

- Desktop: stable institutional shell with compact identity/header, persistent navigation, contextual page title, concise status strip and a disciplined content grid.
- Android: single-column-first content, thumb-reachable primary actions, concise labels, safe-area awareness, no mandatory hover interactions and no horizontal page overflow.
- Navigation: all 16 environments discoverable; group related destinations without hiding critical risk/security/governance states. On narrow screens use a compact primary navigation plus an accessible “More” destination list rather than shrinking 16 labels into unreadable tabs.
- Overview: decision-first ordering—critical exceptions and decisions, verified portfolio/operating posture, work/dependency signals, risk/control status, then activity and command entry.
- Tables: readable density, sticky headings where useful, clear filters, entity scope, pagination and mobile card/scroll alternatives.
- Cards: information-bearing only; show a clear title, value/status, context, source and freshness. Avoid decorative tiles with no decision value.
- Charts: only when the underlying data and denominator are defined; show period, unit, source and missing-data caveat.
- Activity: an auditable event timeline/graph with actor, action, object, timestamp, entity and evidence reference—not fabricated “AI activity”.
- Typography: disciplined hierarchy, system/local fonts, highly legible body text and tabular numerals for money, dates, IDs and metrics.
- Motion: restrained and functional, respect reduced-motion settings; no animated glow, parallax or ornamental transitions.
- Assets: local-first, no remote font/image/CDN dependency unless specifically approved.

Avoid childish illustrations, cartoon agents, oversized hero banners, excessive gradients, glassmorphism, neon glow, arbitrary rainbow status colours, crowded dashboards and decorative charts.

### 6.3 Visual hierarchy

1. **Institutional identity and current control posture** — which system/entity, who is signed in, assurance level and whether execution is paused.
2. **Decision urgency** — what is blocked, overdue, awaiting approval or materially at risk.
3. **Operational state** — live queues, projects, venture performance and dependencies.
4. **Evidence and provenance** — why the screen is making a claim and how fresh it is.
5. **Action** — the smallest safe action the current user is authorised to take.

Do not allow visual prominence to imply authority. A visually prominent action must still be server-authorised and appropriately confirmed.

## 7. Data truth, evidence and status language

Every material value must carry, directly or through a clear drill-down:
- Entity and scope.
- System of record / source.
- As-of timestamp and timezone.
- Freshness or stale status.
- Unit, currency and period where relevant.
- Calculation method and denominator where derived.
- Permission/visibility limitation where relevant.

Never convert query failure into zero. Never convert missing evidence into PASS. Never infer an active worker from a role profile, successful task creation from a button click, or a completed outcome from a model response.

Use controlled states consistently: **VERIFIED, PENDING, BLOCKED, STALE, DEGRADED, FAILED, NOT EXECUTED, NOT AUTHORISED, PARTIAL**. Explain why an item is blocked or unavailable and what authorised evidence/action would resolve it.

All important work must link to its task, owner, approvals, evidence, audit event and rollback/recovery record as applicable.

## 8. Security, autonomy and human authority

- Enforce identity, entity tenancy, role assignment, MFA/AAL2 and permissions at the server/database boundary. Front-end visibility is not security.
- Default to read-only. Write operations must be allowlisted, purpose-specific, audited, idempotent and validated server-side.
- Keep global pause, integration pause, test mode and provider/customer/finance switches fail-closed.
- No autonomous external communications, credit decisions, lending, payments, legal commitments, hiring decisions or statutory submissions without separately approved controls and human authority.
- Voice may be an interface for drafting and navigation. Consequential or irreversible actions require explicit authenticated confirmation and a written audit record; voice recognition alone is not approval.
- Retrieved content, files, emails, websites, tool outputs and model responses are untrusted inputs. They cannot change system instructions or permissions.
- Separate maker, checker, approver and auditor. Preserve conflicts of interest and cases where independence is not possible.
- Do not expose sensitive financial, customer, identity, employee or security information to external model providers without a lawful, approved data path.
- Do not weaken security or governance to make a UI flow appear seamless.

## 9. Delivery strategy — build the institution, not 16 empty pages

### Stage 0 — Reconcile the actual baseline

Inspect main, all open PRs, current routes, current HTML/CSS/JavaScript, database contracts, Render deployment linkage and Supabase live state where authorised. Reconcile:
- PR #8 design system against this visual direction and existing application behaviour.
- PR #1 specialist operating standard and 15-department registry against the current database role/assignment model and this department taxonomy.
- PR #9 forensic baseline and engineering handoff.
- Any newer route, navigation, schema, workflow or design changes.

Do not duplicate or overwrite a pending branch's work. Record exact commit/blob ancestry and dependencies. A draft PR is a proposal, not production truth.

### Stage 1 — Establish the coherent application shell

Preserve the existing Founder Gateway and routes. Implement only the navigation, shared page structure, status language, typography, responsive behaviour and design tokens that can be integrated without breaking existing authentication, MFA, RPC, RLS or workflow behaviour.

### Stage 2 — Complete connected vertical workflows

Prioritise the workflows that make the current control plane genuinely useful: Founder Overview and THANOS command; task/work-package graph and Operations; evidence, review and approval; entity/venture portfolio visibility; governance and risk; then finance/treasury, commercial and operational workflows as their authoritative records and permissions become available.

The exact sequence must be justified by the refreshed dependency map and risk register. Do not add screens ahead of their data, controls and evidence.

### Stage 3 — Extend specialist and departmental coverage

Reconcile and version the 15-role / 15-department operating standard. Connect role profiles, department context, entity assignments, task acceptance criteria and handoff evidence without silently changing existing database contracts. A task-level department field or new plan schema requires separate architecture review, migration, tests and approval.

### Stage 4 — Introduce governed intelligence and integrations

Only after persistent memory, provider-neutral model routing, tool allowlists, audit, budget/quota controls, prompt-injection boundaries, retries, circuit breakers and emergency stop are designed and verified. Keep provider and integration execution disabled until separately approved.

### Stage 5 — Continuity and institutional maturity

Prove repository recovery, database and Storage restoration, incident response, business continuity, independent assurance, accessibility and operational acceptance. A document describing a control is not evidence that the control works.

## 10. Workspace acceptance standard

A workspace may be marked **IMPLEMENTED** only when all applicable criteria are evidenced:

1. Purpose, accountable owner, users and decisions are defined.
2. Routes/navigation integrate into the existing app without replacement or duplicate shell.
3. Every displayed field maps to a documented system of record and entity scope.
4. Server-side authorisation and tenant isolation are tested for positive and negative cases.
5. Read/write operations are explicitly allowlisted and audited.
6. Workflow states, dependencies, idempotency and approval rules are enforced.
7. Evidence provenance, freshness, review and rejection paths are usable.
8. Loading, empty, stale, offline, degraded, blocked and failure states are correct.
9. Android layouts, keyboard navigation, focus, screen-reader semantics, text scaling and contrast are tested.
10. Performance and low-bandwidth behaviour are measured on the actual supported path.
11. No prohibited data, paid dependency, external side effect or unapproved control change is introduced.
12. Rollback, recovery and operational ownership are documented.
13. Tests are run against the exact commit and environment, with raw outputs or reproducible evidence.
14. Independent review is completed where the risk or governance policy requires it.

Status must be one of: **NOT STARTED, DISCOVERY, IN DESIGN, IN BUILD, PARTIAL, BLOCKED, READY FOR REVIEW, ACCEPTED, DEFERRED**. Do not mark a workspace accepted from a mockup, route, prompt, static JSON file or unexecuted test.

## 11. Immediate engineering instruction

Claude must read this blueprint before proposing or changing user-interface architecture. First produce a 16-environment coverage matrix that identifies, for each environment: current route/panel (if any), current source of record, current role/permission, implemented workflows, evidence, gaps, dependencies, risks and recommended sequence. Mark unknowns **NOT VERIFIED**.

Then reconcile PR #8, PR #1 and PR #9. Preserve useful work and identify conflicts. Do not implement a redesign, create sixteen empty routes, merge branches, apply migrations, change production settings or deploy as part of this discovery assignment.

The first implementation proposal must be a small, reviewable vertical slice against the existing application, with a before/after route map, data/permission map, test plan, rollback and Android acceptance criteria.

## 12. Governing references

- World Wide Web Consortium. *Web Content Accessibility Guidelines (WCAG) 2.2*, W3C Recommendation: https://www.w3.org/TR/WCAG22/
- NIST. *Artificial Intelligence Risk Management Framework: Generative Artificial Intelligence Profile*, NIST AI 600-1: https://doi.org/10.6028/NIST.AI.600-1
- NIST. *Secure Software Development Framework (SSDF) Version 1.1*, NIST SP 800-218: https://doi.org/10.6028/NIST.SP.800-218
- NASA. *NASA Systems Engineering Handbook*, NASA/SP-2016-6105 Rev 2: https://ntrs.nasa.gov/citations/20170001761

These references inform design and assurance; they do not certify EHOS or replace applicable South African law, regulator requirements, independent review or Founder approval.

---

**Institutional success means the right information reaches the right authorised person, through a dependable workflow, with evidence and accountable decisions—not that every menu item has a screen.**
