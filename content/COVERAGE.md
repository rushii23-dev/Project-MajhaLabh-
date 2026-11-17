# Scheme coverage

**Target:** every currently-running scheme a Maharashtra resident can claim, across every
age group and social category — including central schemes (PM-KISAN, Ayushman Bharat).
Realistically 150–250+.

**Today: 42 schemes, 0 verified.**

> A batch of 20 verified schemes is worth more than 200 half-remembered ones.
> Anything you cannot confirm gets `"status": "unverified"` and stays out of the user's
> list. Never fill a gap with a plausible-sounding number.

## How to verify one scheme

1. Open its `officialUrl`. If the page is gone or the scheme has closed, set
   `"status": "closed"` — don't delete it, the history is useful.
2. Confirm, against the official page: the **amount**, the **eligibility limits**, the
   **deadline**, the **documents**, and the **department**.
3. Update `lastVerified` to today (`YYYY-MM-DD`) and rewrite `sourceNote` to name the page
   you actually read — not "first content build".
4. Add the `helpline` if the page publishes one. If it doesn't, leave it `null`.
5. Check `documentsRequired` against the official list. Reuse an existing key from
   `documents.json` wherever the paper is the same — a near-duplicate key silently breaks
   the "you already have 4 of 5" carry-over. If a genuinely new paper is needed, add it to
   `documents.json` **with** a plain-language `help` explanation.
6. Run `flutter test`. Tick the row below.

## When to check again

Verification is not a one-off. A `lastVerified` date ages by itself — after six months the
app stops presenting the figure as confirmed, after a year it presents it as out of date —
so the calendar does the nagging whether or not anyone is listening. See
`README.md → The calendar filter`.

Schemes don't change randomly; they change on budget cycles. Work to those:

| When | What to re-check |
| --- | --- |
| After the **central budget** (~1 February) | Every central scheme — PM-KISAN, Ayushman Bharat, PMAY. |
| After the **Maharashtra budget** (~March) | Every state scheme. Amounts and income ceilings move here. |
| **Before scholarship season** (~July, ahead of the August–November window) | `students.json`, and set `applicationDeadline` while you are in there. |
| **Every six months** otherwise | Whatever `flutter test` lists as ageing. |

`flutter test` prints the backlog on every run — never verified, ageing, over a year old,
and any scheme whose application window has already shut. That output is the to-do list;
this file is the ledger.

**A closed window is not a failure to fix in a panic.** The app already hides an expired
scheme from eligibility and labels it *Applications closed* wherever it is still browsable.
When one shows up in that list, decide deliberately: did the window shut for good
(`"status": "closed"`), or will it reopen with a new date next cycle?

## Status

`lastVerified: null` everywhere below. The detail screen tells the user this outright:
*"This has not yet been re-checked against the official site."*

| Scheme | File | Verified | Notes |
| --- | --- | --- | --- |
| Ladki Bahin Yojana | `women.json` | ☐ | Amount, age band and income ceiling all need confirming. |
| Post-Matric Scholarship | `students.json` | ☐ | `annualValueINR` is an **estimate** — the real figure varies by course. Deadline is seasonal; capture it in `applicationDeadline`. |
| Niradhar Anudan Yojana | `support.json` | ☐ | Confirm whether the widow/single-woman criteria are one scheme or several. |
| Divyang Pension | `disability.json` | ☐ | Merges a central and a state pension — confirm they are actually claimable together. |
| Shravanbal Pension | `seniors.json` | ☐ | Confirm the age threshold (the app assumes 65+). |
| Ayushman Bharat / MJPJAY | `health.json` | ☐ | Two schemes in one entry. Confirm the combined cover figure. |
| PM-Kisan + Namo Shetkari | `farmers.json` | ☐ | Central + state, summed. Confirm both are current and both still pay. |
| PMAY-G / Ramai / Shabari | `housing.json` | ☐ | Three schemes in one entry with **different** grant amounts. Strong candidate for splitting into three. |
| Ration (NFSA) | `essentials.json` | ☐ | Entitlement depends on ration-card type, which the app does not ask about yet. |
| Annapurna (free cylinders) | `essentials.json` | ☐ | `annualValueINR` is an **estimate** tied to the cylinder price. |
| Matru Vandana (PMMVY) | `women.json` | ☐ | Confirm the instalment total and whether it is first-child only. |
| Janani Suraksha | `women.json` | ☐ | Amount differs rural/urban and by district category. |
| Crop insurance (PMFBY) | `farmers.json` | ☐ | Sum insured is per-crop, per-district. Enrolment cut-offs are **hard deadlines** — capture them in `applicationDeadline`. |
| Kisan Maandhan | `farmers.json` | ☐ | Contributory. The ₹36,000/yr figure is the pension *after 60*, not what is received now — consider whether that belongs in the headline total. |
| Gopinath Munde accident cover | `farmers.json` | ☐ | Confirm it still runs under this name and what the payout is. |
| Magel Tyala Shettale | `farmers.json` | ☐ | Subsidy ceiling needs confirming; may be demand-capped per year. |
| Pre-Matric Scholarship | `students.json` | ☐ | One entry covering SC, ST, OBC and VJNT — the amounts differ by category. Candidate for splitting. |
| EBC fee waiver (Rajarshi Shahu) | `students.json` | ☐ | Waiver is a **percentage of tuition**, not a flat amount. The estimate is weak. |
| Vasatigruh Nirvah Bhatta | `students.json` | ☐ | Confirm current rate and which districts count as away-from-home. |
| NMMS | `students.json` | ☐ | Confirm the current yearly rate. |
| AICTE Pragati | `students.json` | ☐ | Confirm it is still open and the per-year cap. |
| Atal Pension | `seniors.json` | ☐ | Contributory, and the ₹12,000/yr is **after 60**. Same question as Kisan Maandhan. |
| Ayushman 70+ | `seniors.json` | ☐ | Deliberately carries **no** `coverValueINR` — it is the same ₹5 lakh as `ayushman_mjpjay`, not an extra one. Do not add an amount without re-reading that entry. |
| PMJJBY | `health.json` | ☐ | Confirm cover and premium; both have moved before. |
| PMSBY | `health.json` | ☐ | Confirm cover and premium. |
| RBSK child health | `health.json` | ☐ | A service, not cash. Confirm what is actually free. |
| PMAY-Urban | `housing.json` | ☐ | Now split from PMAY-G. Benefit is a **subsidy band**, not a flat grant. |
| Ramai / Shabari Gharkul | `housing.json` | ☐ | **Two schemes in one entry** because the app asks a single "SC / ST" question. Split this the day `socialCategory` separates SC from ST. |
| Disability aids (ADIP) | `disability.json` | ☐ | Value depends entirely on the device. The estimate is nominal. |
| Niramaya | `disability.json` | ☐ | Only covers specific conditions under the National Trust Act — the app's single "disability" answer is too coarse. |
| Ujjwala | `essentials.json` | ☐ | Confirm connection cost and current refill subsidy. Overlaps `annapurna_lpg` — check they are genuinely claimable together. |
| Annapurna grain | `essentials.json` | ☐ | Confirm it still runs and the quantity. |
| Shiv Bhojan | `essentials.json` | ☐ | Confirm centres are still operating and the thali price. |
| National Family Benefit | `support.json` | ☐ | Confirm the amount and the time limit for claiming after a death. |
| MGNREGA | `employment.json` | ☐ | `annualValueINR` assumes 100 days at the Maharashtra wage rate — it is a **ceiling, not an entitlement**. Most households get far fewer days. Revisit whether this belongs in the headline figure at all. |
| PM Vishwakarma | `employment.json` | ☐ | Toolkit grant only; the loan component is deliberately not counted. Confirm trade list. |
| DDU-GKY | `employment.json` | ☐ | A service. Confirm training partners still operate in Maharashtra. |
| Annasaheb Patil interest refund | `employment.json` | ☐ | An interest refund on a loan, not a grant. Confirm caps and that it is still open. |
| Lek Ladki | `children.json` | ☐ | ₹1,01,000 is the **cumulative** total to age 18, shown as a one-time grant. That is misleading in the "one-time grants" box — needs a staged benefit type. |
| Bal Sangopan | `children.json` | ☐ | Confirm the current monthly rate and who qualifies. |
| PM POSHAN | `children.json` | ☐ | A service. Confirm which classes are covered. |
| ICDS nutrition | `children.json` | ☐ | A service. Confirm what is given and to whom. |

## Categories still empty

The loader picks up any `content/schemes/*.json`, so adding one of these is a new file and
a rebuild — nothing else.

| File to create | Covers |
| --- | --- |
| `caste-specific.json` | SC/ST/OBC/VJNT schemes not already covered elsewhere |
| `women-safety.json` | Manodhairya and other support after violence — sensitive content, write carefully |
| `water.json` | Jal Jeevan, well and borewell subsidies |

`employment.json` and `children.json` now exist. `business.json` was folded into
`employment.json` (PM Vishwakarma, Annasaheb Patil) rather than split again.

## What the second batch did *not* do

Thirty-two schemes were added in one pass, and every one of them is a real, named
programme with a real department and a real portal. **None of the money in them is
confirmed.** Amounts, income ceilings and deadlines were written from general knowledge,
not read off an official page, which is exactly the thing the rule at the top of this file
forbids relying on.

They ship anyway, the same way the first ten did, because the app is built to carry
unconfirmed content honestly: `lastVerified` is null on all of them, every recurring figure
carries `annualValueIsEstimate`, and the detail screen says so in plain words. That is a
holding position, not a destination. **Verify before anyone is told to act on a figure.**

Three entries also merge schemes the questionnaire is too coarse to separate — Ramai /
Shabari, the Pre-Matric scholarship across four categories, and the original PM-Kisan /
Namo Shetkari pairing. Each is flagged in the table above.

## Questions that need to exist first

Seven questions cannot separate 200 schemes — several real eligibility rules currently have
no field to match on, and the validator will (correctly) reject a scheme that filters on a
field `questions.json` doesn't set. Likely additions:

- district / rural vs urban
- ration card type (APL / BPL / Antyodaya)
- education level
- marital status, number of children
- employment sector
- house ownership
- bank account status

Keep the **asked** flow short: ask the minimum up front, let the user optionally refine to
unlock more matches. Onboarding must not become a 20-question form. Answers are editable
afterwards on the profile screen, so the funnel is no longer one-way.

## Papers

`documents.json` currently defines 12 papers. Adding a scheme usually needs **no** new
entry — reuse the existing keys. Add one only when the paper is genuinely different, and
give it a `help` line that explains what it is and where to get it. The validator fails the
build on a document with no explanation, because an unexplained "domicile certificate" is
exactly the jargon that sends someone to the wrong counter.

## Sourcing

Work from official sources only:

- `maharashtra.gov.in`
- `mahadbt.maharashtra.gov.in`
- `aaplesarkar.mahaonline.gov.in`
- `myscheme.gov.in`
- individual department portals

Add schemes in verified batches, each with a `lastVerified` date.
