# Scheme coverage

**Target:** every currently-running scheme a Maharashtra resident can claim, across every
age group and social category — including central schemes (PM-KISAN, Ayushman Bharat).
Realistically 150–250+.

**Today: 10 schemes, 0 verified.**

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

## Categories still empty

The loader picks up any `content/schemes/*.json`, so adding one of these is a new file and
a rebuild — nothing else.

| File to create | Covers |
| --- | --- |
| `employment.json` | Skill training, self-employment loans, MGNREGA, unemployment support |
| `caste-specific.json` | SC/ST/OBC/VJNT schemes not already covered elsewhere |
| `children.json` | Anganwadi, nutrition, girl-child savings, school schemes |
| `business.json` | Small-trader and artisan schemes, PM Vishwakarma |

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
