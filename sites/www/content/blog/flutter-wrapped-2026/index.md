---
title: "Flutter Wrapped 2026"
description: >-
  A look back at a year of community contributions across the Flutter GitHub
  organization
publishDate: 2026-12-15
author: piinks
coverImage:
  alt: >-
    Flutter 2026 Wrapped text with the Flutter logo glowing in white
    over undulating blue and cyan iridescent light waves.
  url: images/hero.webp
socialImage: images/hero-cover.webp
category: news
layout: blog
---

Welcome back to Flutter Wrapped! Just like [last year](https://g.dev/flutter/blog-wrapped26-2025), we pulled the numbers across [`github.com/flutter`](https://g.dev/flutter/blog-wrapped26-github-org) from December 1, 2025 through November 30, 2026\* to see what the community built together.

The short version: we shipped a lot more code, welcomed a lot more new contributors, and saw a much quieter issue tracker. What makes those gains even cooler is that they happened while Material and Cupertino were under a code freeze from April through August so we could decouple them from the Flutter SDK into their own packages.

## Pull requests and velocity

Across all public repositories in the `flutter` organization, 11,042 pull requests were merged over the past 12 months. That is 1,621 more than last year (+17.2%). Contributors accounted for 7,399 of those PRs (67.0%), and automated rolls and bots made up the other 3,643 (33.0%).

| Scope | Merged PRs (This Year) | Last Year | Change | Contributor Authored | Rolls & Bots |
| --- | :---: | :---: | :---: | :---: | :---: |
| **`org:flutter` (all public repos)** | 11,042 | 9,421 | +17.2% | 7,399 (67.0%) | 3,643 (33.0%) |
| **`flutter/flutter`** | 6,254 | 5,435 | +15.1% | 3,796 (60.7%) | 2,458 (39.3%) |
| **`flutter/packages`** | 1,521 | 898 | +69.4% | 1,112 (73.1%) | 409 (26.9%) |

The biggest jump was in `flutter/packages`, up 69.4% year-over-year. A huge piece of that came from the decoupling project moving Material and Cupertino out of the Flutter SDK into `material_ui` and `cupertino_ui`. Those two new packages brought in 416 merged PRs on their own: 329 for `material_ui` and 112 for `cupertino_ui` (25 PRs touched both), accounting for about two-thirds of the year-over-year increase in `flutter/packages`.

The rest of `flutter/packages` grew too. Even without those 416 PRs, the repo still landed 1,105 PRs compared to 898 last year (+23.1%). Contributor authored PRs in `flutter/packages` climbed 53.0% (from 727 to 1,112), and the share of closed PRs that merged went from 38.9% last year to 50.6% this year.

Meanwhile, `flutter/flutter` grew 15.1% (from 5,435 to 6,254 merged PRs) despite Material and Cupertino being frozen from April to August while the code moved.

Here are the top 5 most active repositories by merged PRs:

1.  `flutter/flutter`: 6,254 PRs (+15.1%)
1.  `flutter/packages`: 1,521 PRs (+69.4%)
1.  `flutter/website`: 886 PRs (+16.3%)
1.  `flutter/dart-intellij-third-party`: 399 PRs
1.  `flutter/codelabs`: 396 PRs

## Issues closed and a big year-over-year shift

Across the organization, 7,327 issues were closed over the past 12 months, and 86.1% of them (6,311) were closed as `completed`. In `flutter/flutter` (which also tracks issues for `flutter/packages`), 5,749 issues were closed.

| Scope | Total Closed | Completed | Not Planned | Duplicate | New Issues Filed |
| --- | :---: | :---: | :---: | :---: | :---: |
| **`org:flutter` (all public repos)** | 7,327 | 6,311 (86.1%) | 501 | 515 | 7,674 |
| **`flutter/flutter`** | 5,749 | 4,869 (84.7%) | 376 | 504 | 6,449 (2,056 still open) |

If you remember [last year's Wrapped](https://g.dev/flutter/blog-wrapped26-2025), `flutter/flutter` closed 10,292 issues, so 5,749 is a 44.1% drop. Incoming issue volume fell alongside it, from 9,517 opened across 2025 to 6,449 over the last 12 months (-32.2%). Looking at the labels, two big factors explain most of that change:

First, our infrastructure and DeviceLab were way quieter. Closed `team-infra` issues dropped 68.0% (from 2,183 down to 698), and `infra: device lab` closures fell 66.2% (from 1,550 down to 524). Fewer flakes meant over a thousand fewer noisy issues churning through the tracker.

Second, far fewer issues had to be closed as invalid, duplicate, or stale—we're getting a much clearer signal from our issue reports! In `flutter/flutter`, the share of closed issues resolved as `completed` jumped from 69.3% last year to 84.7% this year (+15.4 points):

- Closed as `not planned`: 2,037 to 376 (-81.5%)
- `waiting for customer response` closures: 880 to 214 (-75.7%)
- `r: invalid` closures: 959 to 274 (-71.4%)
- Closed as `duplicate`: 1,105 to 504 (-54.4%)

You can see when that drop happened in the quarterly numbers for `flutter/flutter`:

| Quarter | Issues Opened | Issues Closed |
| --- | :---: | :---: |
| 2025 Q1 | 3,039 | 3,217 |
| 2025 Q2 | 2,609 | 3,160 |
| 2025 Q3 | 2,141 | 2,532 |
| 2025 Q4 | 1,728 | 1,572 |
| 2026 Q1 | 1,454 | 1,430 |
| 2026 Q2 | 1,526 | 1,355 |
| 2026 Q3 | 1,663 | 1,367 |
| 2026 Q4 (Oct-Nov) | 1,325 | 1,143 |

## New and returning contributors

Over the past 12 months, 744 unique contributors landed PRs across the Flutter GitHub organization. Contributor numbers in `flutter/flutter` grew substantially compared to last year:

| Repository | Unique Contributors | First-Time Contributors |
| --- | :---: | :---: |
| **`flutter/flutter`** | 435 (+31.4% from 331) | 278 (+72.7% from 161) |
| **`flutter/packages`** | 242 | 177 |
| **Combined (`flutter/flutter` + `flutter/packages`, deduplicated)** | 585 | 393 |

Welcome to the 393 brand-new contributors who merged their very first PR in `flutter/flutter` or `flutter/packages` this year! That includes 31 people who made their first contribution to _both_ repos in the same 12 months.

## Launching the Contributor Ladder and `flutter/rfc`

Two big community launches happened this year to make Flutter's governance and design process more open.

We rolled out a [new contribution model](https://g.dev/flutter/blog-wrapped26-governance) ([flutter/flutter#186415](https://g.dev/flutter/blog-wrapped26-contribution-model)) and launched [`flutter/contributors`](https://g.dev/flutter/blog-wrapped26-contributors) as the home for the Flutter Contributor Ladder, our public roster, and quarterly reviews. Anyone who contributes starts as a **Contributor**. Reaching 10+ contributions over a rolling 12 months makes you eligible for **Reviewer** (GitHub Triage permissions for labeling issues and doing first-pass PR reviews). Reaching 30+ contributions with at least 10 merged PRs makes you eligible for **Committer**, which comes with write access, binding review approvals, and merge queue authority.

While `flutter/contributors` tracks merged PRs, code reviews, and issues filed automatically, our quarterly reviews also leave room for work that scripts miss, like issue triage, verifying repros, reviewing RFCs, and mentoring. We also introduced **Dasher Emeritus** ([`EMERITUS.md`](https://g.dev/flutter/blog-wrapped26-emeritus)) to recognize alumni who step back from active GitHub work while keeping them in the loop on Discord and the upcoming `flutter-contributors` Google Group (including invites to the Contributor Roundtable and Dash Forum). Our first quarterly review kicked off in November ([flutter/contributors#10](https://g.dev/flutter/blog-wrapped26-first-review)) with 42 community contributors nominated to join the ladder or move up a tier.

Earlier this year, we also launched [`flutter/rfc`](https://g.dev/flutter/blog-wrapped26-rfc). In the past, major proposals lived in standalone Google Docs that were easy to lose track of. Moving design docs and proposals into a GitHub repo makes them searchable, version-controlled, and much easier for anyone in the community to find and comment on through PRs. So far, 12 RFCs have been published (including Android ADPF integration, Kotlin in first-party plugins, pluggable CI, and the Contributor Ladder itself), and 14 proposals are open for feedback right now.

## Community All-Stars

Just like last year, we want to highlight contributors who aren't compensated as part of their full-time work to build Flutter (like Googlers and partner teams). Thank you all for the time and work you put into Flutter!

### Most prolific community authors

Our top community author crossed 100 merged PRs this year! Here are the top 5 across the `flutter` org:

1.  [**@AbdeMohlbi**](https://github.com/AbdeMohlbi): 107 merged PRs
    - 97 in `flutter/flutter`
    - 5 in `flutter/packages`
    - 4 in `flutter/website`
    - 1 in `flutter/codelabs`
1.  [**@ahmedsameha1**](https://github.com/ahmedsameha1): 91 merged PRs
    - 88 in `flutter/flutter`
    - 3 in `flutter/packages`
1.  [**@JavadAsadi**](https://github.com/JavadAsadi): 44 merged PRs
    - 32 in `flutter/dart-intellij-third-party`
    - 12 in `flutter/flutter-intellij`
1.  [**@rkishan516**](https://github.com/rkishan516): 41 merged PRs
    - 39 in `flutter/flutter`
    - 2 in `flutter/website`
1.  [**@navaronbracke**](https://github.com/navaronbracke): 39 merged PRs
    - 35 in `flutter/flutter`
    - 2 in `flutter/website`
    - 2 in `flutter/packages`

Per-repo top 5:

- **`flutter/flutter`**
  1.  [@AbdeMohlbi](https://github.com/AbdeMohlbi) (97)
  1.  [@ahmedsameha1](https://github.com/ahmedsameha1) (88)
  1.  [@rkishan516](https://github.com/rkishan516) (39)
  1.  [@navaronbracke](https://github.com/navaronbracke) (35)
  1.  [@mvincentong](https://github.com/mvincentong) (16)
- **`flutter/packages`**
  1.  [@ValentinVignal](https://github.com/ValentinVignal) (17)
  1.  [@Mairramer](https://github.com/Mairramer) (13)
  1.  [@theprantadutta](https://github.com/theprantadutta) (8)
  1.  [@nateshmbhat](https://github.com/nateshmbhat) (7)
  1.  and a tie at 6 between [@mackings](https://github.com/mackings) and [@toyaji](https://github.com/toyaji)

### Top issue reporters from the community

Our top reporter this year filed 45% more issues than last year's top spot (29 vs. 20). Huge thanks to our top reporters across the org:

1.  [**@khusantoy**](https://github.com/khusantoy): 29 issues
1.  [**@navaronbracke**](https://github.com/navaronbracke): 25 issues
1.  [**@jwinarske**](https://github.com/jwinarske): 18 issues
1.  [**@dzolotov**](https://github.com/dzolotov): 17 issues (tie)
1.  [**@LahaLuhem**](https://github.com/LahaLuhem): 17 issues (tie)

In `flutter/flutter`, the top 5 were:

1.  [@navaronbracke](https://github.com/navaronbracke) (23)
1.  [@jwinarske](https://github.com/jwinarske) (18)
1.  [@dzolotov](https://github.com/dzolotov) (17)
1.  [@LahaLuhem](https://github.com/LahaLuhem) (17)
1.  and a tie at 14 between [@dbebawy](https://github.com/dbebawy) and [@kaluli123123](https://github.com/kaluli123123).

### Most diligent community reviewers

A single PR often goes through multiple rounds of review before it lands, so we ranked reviewers by the number of **unique merged PRs** they reviewed, with total review rounds in parentheses:

1.  [**@navaronbracke**](https://github.com/navaronbracke): 125 PRs reviewed (286 review rounds)
1.  [**@AbdeMohlbi**](https://github.com/AbdeMohlbi): 71 PRs reviewed (88 review rounds)
1.  [**@wolfenrain**](https://github.com/wolfenrain): 11 PRs reviewed (15 review rounds)
1.  [**@Hari-07**](https://github.com/Hari-07): 10 PRs reviewed (15 review rounds)
1.  [**@rkishan516**](https://github.com/rkishan516): 9 PRs reviewed (23 review rounds)

Per-repo top 5 (by unique merged PRs reviewed):

- **`flutter/flutter`**
  1.  [@navaronbracke](https://github.com/navaronbracke) (113)
  1.  [@AbdeMohlbi](https://github.com/AbdeMohlbi) (57)
  1.  [@wolfenrain](https://github.com/wolfenrain) (11)
  1.  [@rkishan516](https://github.com/rkishan516) (9)
  1.  and a tie at 8 between [@huycozy](https://github.com/huycozy) and [@Hari-07](https://github.com/Hari-07)
- **`flutter/packages`**
  1.  [@AbdeMohlbi](https://github.com/AbdeMohlbi) (14)
  1.  [@navaronbracke](https://github.com/navaronbracke) (12)
  1.  [@Mairramer](https://github.com/Mairramer) (3)
  1.  and a tie at 2 between [@Hari-07](https://github.com/Hari-07) and [@theprantadutta](https://github.com/theprantadutta)

---

Thanks to everyone who filed an issue, reviewed a PR, shipped a fix, or jumped into a discussion this year. If you want to get involved in 2027, check out [`flutter/contributors`](https://g.dev/flutter/blog-wrapped26-contributors), browse open proposals in [`flutter/rfc`](https://g.dev/flutter/blog-wrapped26-rfc), or come say hi on the [Flutter Discord](https://g.dev/flutter/blog-wrapped26-discord). See you next year!

_\*Note on year-over-year comparisons: Last year's Flutter Wrapped was compiled on December 12, 2025 (covering Jan 1 to Dec 12, 2025), while this post covers a full 12 months (Dec 1, 2025 to Nov 30, 2026)._
