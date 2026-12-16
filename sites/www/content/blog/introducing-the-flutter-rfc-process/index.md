---
title: "Introducing the Flutter RFC Process: Open Architectural Design on GitHub"
description: >-
  Flutter design documents now live on GitHub. Learn how the flutter/rfc
  repository and RFC process make architectural design open,
  version controlled, and easier to review.
publishDate: 2026-12-17
author: jtmcdole
coverImage:
  alt: "Dash sitting on a park bench, reading a newspaper titled Flutter News."
  url: images/hero.webp
category: news
layout: blog
---

As Flutter has matured into a multiplatform UI toolkit
powering millions of applications across
iOS, Android, web, Windows, macOS, Linux, and embedded systems,
our engineering surface area has grown dramatically.
Behind every smooth animation, every platform channel refactor,
and every new widget layout primitive lies an extensive trail of
architectural thinking, trade-off evaluations, and community feedback.

Historically, that architectural discussion
took place across disparate channels:
Google Docs drafted using private templates,
lengthy Google Drive comment threads,
dispersed GitHub issue comments, and informal team syncs.
While Google Docs served the project well,
this workflow created subtle barriers for
our global open source community.

That's why, earlier this year, we changed how Flutter is engineered.
We launched the [`flutter/rfc`](https://github.com/flutter/rfc) repository
and a unified, open-source-first **Request for Comments (RFC)** process.
All new design documents for the Flutter project are now
authored, reviewed, and preserved as
version-controlled Markdown directly on GitHub.
This post explains how the process works and how you can take part.

## Solving the design-doc friction

For years, community members who wanted to propose or evaluate
deep architectural changes had to navigate a bifurcated system.
Google Docs required Google accounts,
often ran into enterprise sharing friction,
suffered from broken links when files moved,
and lacked native integration with
Flutter's GitHub issues and code triage workflows.

More importantly, design discussions frequently leaked into
code implementation pull requests in `flutter/flutter`.
When an engineer opens a 2,000-line pull request
containing a novel architecture,
reviewers have to evaluate high-level system boundaries
and granular syntax or test coverage at the same time.
If an architectural assumption proved flawed,
days of coding effort were wasted.

The Flutter RFC process is designed to solve these friction points:

* **Disentangling design from code review.**
  By settling architecture, system boundaries, and API contracts
  up front in an RFC, subsequent code reviews in
  `flutter/flutter`, `flutter/packages`, and other repositories
  can focus purely on implementation correctness,
  code quality, test coverage, and performance.
* **100% GitHub-native and version controlled.**
  Anyone with a GitHub account can author an RFC,
  comment on line diffs, suggest edits,
  and track how an architecture evolved over time through Git history.
* **Category taxonomy and predictable indexing.**
  A structured subsystem taxonomy ensures that
  proposals are organized logically and permalinks never break.
* **Federated, lightweight velocity.**
  Instead of funneling proposals through an opaque, centralized committee,
  domain-specific subsystem tech leads (TLs) steward reviews
  with clear timelines.

## The architectural taxonomy (RFC 000.0001)

One of the foundational pieces of this rollout is
[RFC 000.0001: Flutter Architecture & Reference Taxonomy](https://github.com/flutter/rfc/blob/main/rfc/000.0001-flutter-architecture-and-reference-taxonomy.md).
To prevent arbitrary naming schemes,
every RFC receives a structured identifier based on
the primary architectural subsystem it modifies:

```plaintext
AAA.NNNN
```

The identifier has two parts:

* `AAA` (subsystem category):
  a three-digit classification that identifies the domain,
  such as `120` for the framework rendering layer
  or `210` for engine graphics backends.
* `NNNN` (sequential index):
  a four-digit, zero-padded number (`0001`–`9999`)
  assigned when the RFC is approved.

### The subsystem map

The taxonomy provides a clear map of Flutter's end-to-end architecture:

| Category range | Subsystem domain | Examples |
| :--- | :--- | :--- |
| **`000`** | **General, Process, & Meta** | Governance (`010`), Release Cycles (`020`), Breaking Changes & Deprecations (`030`) |
| **`100`** | **Flutter Framework Core** | Foundation (`110`), Rendering (`120`), Widgets (`130`), Gestures (`140`), Animations (`150`), Semantics/A11y (`160`), Text Editing (`170`) |
| **`200`** | **Flutter Engine & Graphics** | Graphics Backends & Impeller (`210`), Compositing (`220`), Text Core (`230`), Input Core (`240`), Engine Shell & Dart VM (`250`) |
| **`300`** | **Design Systems & UI** | Platform Design Systems (`310`), Adaptive UI (`320`), Assets & Images (`330`) |
| **`400`** | **Embedders & Platform Integration** | Mobile (`410`), Web (`420`), Desktop (`430`), Plugins & FFI/Native Assets (`440`), Embedded/Automotive (`450`) |
| **`500`** | **Developer Experience & Utilities** | Flutter CLI (`510`), DevTools & Profiling (`520`), Testing (`530`), IDE Protocols & DAP (`540`) |
| **`600`** | **Infrastructure & EngProd** | CI/CD & LUCI Recipes (`610`), Build Systems (`620`) |
| **`700`** | **Documentation & Ecosystem** | API Doc Standards (`710`), `pub.dev` Packages (`720`), Localization (`730`), Contributor Programs (`740`) |

### Numbering lifecycle

In fast-moving repositories,
proposing an RFC number before review inevitably leads to collisions
when multiple drafts compete for the same sequential slot.

To eliminate merge conflicts, all proposals start in draft status
using `.0000` as a placeholder index:

```mermaid
flowchart LR
    A["1. Draft phase<br/>(rfc/AAA.0000-title.md)"] --> B["2. Review and socialization<br/>(async PR and feedback)"]
    B --> C["3. Number allocation<br/>(assign sequential AAA.NNNN)"]
    C --> D["4. Merged and immutable<br/>(permanent record in main)"]
```

During drafting, a proposal lives at `rfc/AAA.0000-my-proposal-title.md`.
Only when all required subsystem TL approvals are recorded
and the proposal is ready to land
does the author assign the next sequential index
(for example, `110.0042`) and update the frontmatter.
Once merged, that number is permanent and never recycled.

## When to write an RFC

We believe strongly in developer velocity.
The vast majority of day-to-day contributions in Flutter
**don't** require an RFC.
[RFC 000.0002](https://github.com/flutter/rfc/blob/main/rfc/000.0002-flutter-rfc-review-process.md)
explicitly outlines the documentation threshold
so contributors know exactly what's expected.

**The old way.**
Unclear boundaries around when a design doc was required.
Some small features languished waiting for multi-page docs,
while massive subsystem shifts occasionally landed
without broad architectural socialization.

**The new way.**
A clear three-tiered model:
one-pagers (an issue or PR),
two-pagers (informal cross-subsystem alignment),
and formal RFCs (mandatory only for boundary shifts,
breaking changes, new primitives, and protocols).

### The three-tier threshold

The amount of documentation a change needs depends on its scope:

1. **One-pagers (issue or PR description; no RFC needed).**
   Bug fixes, localized features, internal performance refactors,
   and optimizations that remain within a single subsystem.
   Document these directly in the GitHub issue or pull request description.
2. **Two-pagers (lightweight alignment; no formal RFC needed).**
   Cross-subsystem features that consume existing public APIs
   without altering API or ABI contracts.
   Coordinate informally with the affected subsystem leads
   through GitHub issues, discussions, or Discord.
3. **Full design docs (formal RFC in `flutter/rfc` required).**
   A formal RFC is required for the following kinds of changes:
   * **Cross-subsystem architectural impact.**
     Changes that cross or alter boundaries between major subsystems
     (for example, framework ↔ engine or engine ↔ embedders).
   * **New foundational primitives.**
     New rendering backends, execution platforms, or embedder shells.
   * **File formats and protocols.**
     Wire protocols, packaging formats, or tooling interop protocols.
   * **Breaking changes and deprecations.**
     Substantive alterations to public API or ABI contracts.
   * **Governance and policies.**
     Changes to release cycles, contributor standards, or style guides.

## The RFC lifecycle and review process

The review workflow established in
[RFC 000.0002](https://github.com/flutter/rfc/blob/main/rfc/000.0002-flutter-rfc-review-process.md)
balances transparency with decisive forward momentum:

```mermaid
sequenceDiagram
    actor Author as RFC author
    participant Repo as flutter/rfc repo
    participant Shepherd as Subsystem TL (shepherd)
    actor Reviewers as Subsystem reviewers

    Author->>Repo: 1. Open draft PR (rfc/AAA.0000-title.md)
    Author->>Repo: 2. Link or file tracking issue in flutter/flutter (label: design doc)
    Shepherd->>Repo: 3. Triage, validate category AAA, and tag stakeholders
    Reviewers->>Repo: 4. Asynchronous review and line comments
    opt High-impact or contentious proposal
        Shepherd->>Reviewers: 5. Schedule 45-minute consultative design review meeting
        Reviewers->>Author: 6. Surface blind spots and edge-case feedback
    end
    opt Final comment period (FCP)
        Shepherd->>Repo: 7. (Optional) Declare 7-day FCP (label: fcp-merge)
    end
    Reviewers->>Repo: 8. Formal GitHub approvals (no pocket vetoes)
    Author->>Repo: 9. Allocate sequential AAA.NNNN (label: assign-rfc-number) and set status: stable
    Shepherd->>Repo: 10. Merge PR to main
```

### Key highlights of the review process

A few principles keep reviews open and moving:

* **Every RFC has a shepherd.**
  The subsystem TL responsible for the primary category `AAA`
  acts as the shepherd, guiding the proposal,
  tagging relevant secondary reviewers,
  and keeping the discussion moving forward.
* **Meetings are for feedback, not decisions.**
  For complex or contentious proposals,
  the shepherd might schedule a 45-minute design review meeting.
  However, meetings are strictly consultative spaces to surface blind spots.
  All binding approvals and decisions occur asynchronously on the GitHub PR.
* **No pocket vetoes.**
  Tagged reviewers have seven calendar days to approve,
  request changes with technical rationale, or delegate to an alternate.
  Inaction within the time window is treated as an abstention,
  so proposals don't stall indefinitely.
* **Final comment period (FCP).**
  Before major decisions land,
  shepherds might trigger an optional seven-calendar-day FCP,
  labeled `fcp-merge`,
  to give the broader community a final window to review.

## Frontmatter standards and diagramming

RFCs adhere to the
[Open Knowledge Format (OKF) specification](https://github.com/GoogleCloudPlatform/knowledge-catalog/blob/main/okf/SPEC.md).
Each document starts with standard YAML frontmatter
that links authors directly to their GitHub profiles:

```yaml
---
type: rfc
rfc: '130.0000' # Placeholder index during draft phase
title: 'Sub-frame Microtask Scheduling in Widget Primitives'
description: 'Optimize event dispatch and microtask draining during high-frequency gesture processing.'
status: draft # Valid states: draft, stable, deprecated
created: 2026-09-14T00:00:00Z
updated: 2026-09-14T00:00:00Z
tags:
  - 130-widgets
  - 140-gestures
authors:
  - https://github.com/contributor
---
```

Because RFCs are native GitHub Markdown documents,
we encourage you to embed [Mermaid](https://mermaid.js.org/) diagrams
(` ```mermaid `) directly in your design docs
for state machines, data flows, and architectural boundaries.
GitHub renders them automatically,
which keeps architectural documentation visual and clear.

## Where architecture lives: source code first

One crucial principle of the process is that
**an approved RFC isn't the final resting place for
architectural documentation**.

Long after an RFC merges,
day-to-day developers and future maintainers won't search through
old RFC pull requests to understand how an API works.
Instead, the permanent architectural truth belongs directly in-tree:
inside the source code comments and the API docs on `api.flutter.dev`,
such as the comprehensive architectural explanations in
[`RenderBox`](https://api.flutter.dev/flutter/rendering/RenderBox-class.html).

When your RFC is approved and you implement the feature in `flutter/flutter`,
embed the architectural context, diagrams, and invariants
established in your RFC directly in the Dart and C++ documentation.

## What's next

The `flutter/rfc` repository is live and ready for your ideas:

1. **Explore the repository.**
   Star and browse [`flutter/rfc`](https://github.com/flutter/rfc).
2. **Read the foundational RFCs.**
   Review
   [RFC 000.0001: Flutter Architecture & Reference Taxonomy](https://github.com/flutter/rfc/blob/main/rfc/000.0001-flutter-architecture-and-reference-taxonomy.md)
   and
   [RFC 000.0002: Flutter RFC Review & Decision Process](https://github.com/flutter/rfc/blob/main/rfc/000.0002-flutter-rfc-review-process.md).
3. **Submit your proposals.**
   If you're planning an architectural initiative,
   breaking change, or new primitive, follow the
   [design document guidelines](https://github.com/flutter/flutter/blob/master/docs/contributing/Design-Documents.md)
   in `flutter/flutter`
   and open a draft PR under `rfc/AAA.0000-your-title.md`.

We look forward to seeing your architectural visions
shape the future of Flutter!
