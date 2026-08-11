# MajhaLabh — content & eligibility engine

This folder is the **brain** of the app: the onboarding questions and the scheme ruleset.
Adding or correcting a scheme is a content change — **no Dart code should need editing.**

## Files

| Path | What it is |
| --- | --- |
| `questions.json` | The questions (bilingual). Each sets one **field** on the user profile. `"step"` decides which screen asks it — see below. |
| `documents.json` | The papers schemes ask for, keyed, bilingual, each with a plain-language explanation. |
| `schemes/*.json` | One file per category. **The filename must equal the `category` of every scheme inside it** — the validator enforces this. |
| `COVERAGE.md` | What is verified, what is pending, what needs re-checking. |

`AppState.load()` discovers `schemes/*.json` through the Flutter asset manifest, so a new
category file needs **only a rebuild** — no code change, no `pubspec.yaml` edit
(`content/schemes/` is already listed as a directory asset).

## The user profile

Answering the questions builds one object:

```json
{
  "lang": "mr",
  "district": "pune",
  "areaType": "rural",
  "ageBand": "21to40",
  "gender": "female",
  "incomeBand": "21kTo2_5L",
  "socialCategory": "obc",
  "occupation": "homemaker",
  "ownsFarmLand": "no",
  "situations": ["kacchaHouse"]
}
```

It is stored **on the device only** (`lib/store.dart`, one versioned JSON blob).
Caste, income, disability and widowhood are sensitive personal data under the DPDP Act;
nothing here is uploaded, and `AppState.clearAllData()` really deletes it.

## Where a question is asked

A question carries an optional `"step"`:

| `step` | Screen | Use it for |
| --- | --- | --- |
| `"details"` | **Your details**, one form before the question flow | Facts a person knows without thinking, and anything with too many options to page through. |
| `"onboarding"` (default) | One question at a time, with a progress bar | Everything that needs a moment's thought. |

Anything unrecognised falls back to `onboarding`, so a typo can never drop a question off
both screens. Moving a question between the two is a **content edit** — the eligibility
engine does not know the difference, and a scheme filters on `district` exactly the way it
filters on `ageBand`.

A `single` question with **more than 8 options** is rendered as a searchable picker rather
than a list of tiles (`Question.isLongList`). That is what keeps the 36 districts usable.

**The details form is a front door, not a gate.** There is no account, no password, no phone
number and no OTP — nothing leaves the phone, so there is nothing for an account to protect.
The name field is optional and never blocks anyone; `AppState.detailsComplete` ignores it.

## The user's name

`Profile.name` is not an answer and not a question — it is a courtesy, so the app can say
"Aai" instead of "Profile 2" when a household checks for several people. An empty name
falls back to "My details" / "माझी माहिती", following the current language rather than
being frozen at whatever was picked on install.

## Matching logic

Mirrors `AppState._matches` in `lib/app_state.dart`. **If you change one, change the other.**

A scheme **matches** when **every** key in its `eligibility` passes:

- Single-value fields (`ageBand`, `gender`, `incomeBand`, `socialCategory`, `occupation`,
  `ownsFarmLand`): the user's value must be **in** the allowed array.
- `situations` (multi-select): the user must have selected **at least one** of the listed values.
- A key that isn't listed = **no constraint** for that field.

```js
function matches(user, scheme) {
  return Object.entries(scheme.eligibility).every(([field, allowed]) => {
    const val = user[field];
    if (field === "situations") {
      return Array.isArray(val) && val.some(v => allowed.includes(v));
    }
    return allowed.includes(val);
  });
}

const eligible = activeSchemes.filter(s => matches(user, s));
```

Note `activeSchemes`, not `schemes` — see below. Two filters run before a scheme can be
called eligible: the **status filter** (a person's decision, applied at load) and the
**calendar filter** (the app's own, applied on every read).

## The status filter

`AppState.load()` keeps **only `"status": "active"`**. Closed and unverified schemes never
reach any screen, and the filter lives in that one place so no screen can forget it.

| `status` | Meaning | Reaches the user? |
| --- | --- | --- |
| `active` | Running, and we are willing to send someone to apply. | **Yes** |
| `closed` | The window shut or the scheme was withdrawn. Kept for history. | No |
| `unverified` | We could not confirm it. **Use this instead of guessing.** | No |

`SchemeStatus.parse` maps any unrecognised value to `unverified`, so a typo hides a scheme
rather than showing a wrong one.

## The calendar filter

`status` is a decision a person made. The two rules below need no decision at all — the app
applies them itself as the days pass, so content that was true when it shipped stops
claiming to be true once it isn't. Mirrors `Scheme.isExpiredOn` / `Scheme.freshnessOn`.

Both read `AppState.today` — one date for the whole frame, so no two screens can disagree
about whether a window is open.

### A shut window

```js
// Date-only and inclusive: the last date to apply is a date you can still apply on.
const daysLeft = deadline === null ? null : days(deadline) - days(today);
const expired  = daysLeft !== null && daysLeft < 0;
```

| Where | What happens to an expired scheme |
| --- | --- |
| `eligible`, `yearlyTotal`, `cashSchemes` | Removed. Its money is not counted. |
| `savedYearlyTotal` | Removed from the sum; the scheme stays in the saved list. |
| `nearMisses` | Never offered. |
| `isEligible` | `false` — no card ever says "you qualify". |
| `matchesRules` | Still `true`, so the detail screen can tick what they did meet. |
| Browse and search | Still listed, labelled **Applications closed**, sorted last. |

Browsing keeps it on purpose: someone who heard the name on the radio should find it and be
told plainly that it closed, rather than be left wondering whether the app simply lacks it.

`isClosingSoonOn` is `true` for the last 30 days, and only then does the UI spend its
alarm colour. A cut-off ten months out is information, not a reason to worry anyone.

### An ageing verification

`lastVerified` is not a boolean. A tick earned two years ago reads as reassurance while the
amount behind it has quietly been revised, so confidence decays without anyone's help:

| Age of `lastVerified` | `Freshness` | What the detail screen says |
| --- | --- | --- |
| never checked (`null`) | `stale` | "has not yet been re-checked against the official site" |
| 0–183 days | `fresh` | "Last checked against the official site on …" |
| 184–365 days | `ageing` | "over six months ago … confirm the figure before you apply" |
| over 365 days | `stale` | "more than a year ago … treat every figure here as out of date" |
| a date in the **future** | `stale` | treated as a content bug, never as a fresher check |

183 days is the ordinary re-check cycle. 365 is the outer limit because both budgets —
central in February, Maharashtra in March — fall inside one year, so anything older has
almost certainly seen a revision nobody has read.

While any recurring scheme behind the headline figure is not `fresh`,
`AppState.eligibleTotalIsUnverified` is true and the reveal screen says so.

## The reveal number

Sum only `benefitType: "recurring"` schemes' `annualValueINR`:

```js
const yearlyTotal = eligible
  .filter(s => s.benefitType === "recurring")
  .reduce((sum, s) => sum + (s.annualValueINR || 0), 0);
```

`oneTime` (housing) and `cover` (health, ration) are real benefits but not recurring cash,
so they are shown separately and **must not** carry `annualValueINR` — the validator rejects
it, because it would silently inflate the headline figure.

## Scheme schema

```jsonc
{
  "id": "ladki_bahin",              // unique across ALL files
  "category": "women",              // must equal the filename
  "chipColor": "coral",             // coral | sage | blue

  // ---- the receipt ----
  "status": "active",               // active | closed | unverified
  "lastVerified": null,             // "YYYY-MM-DD", or null if never checked
  "officialUrl": "https://…",       // https only
  "sourceNote": { "en": "…", "mr": "…" },
  "department":  { "en": "…", "mr": "…" },
  "helpline": null,                 // "1800-…" or null — never invent one

  // ---- what it's worth ----
  "benefitType": "recurring",       // recurring | oneTime | cover
  "benefit": { "en": "₹1,500 every month", "mr": "दर महिना ₹१,५००" },
  "annualValueINR": 18000,          // recurring only, > 0
  "annualValueIsEstimate": true,    // optional; adds the "approx — verify" label
  "oneTimeValueINR": 120000,        // oneTime only, > 0
  "coverValueINR": 500000,          // cover only

  // ---- how to get it ----
  "applicationMode": "both",        // online | offline | both
  "applicationDeadline": null,      // "YYYY-MM-DD", or null for ongoing
  "documentsRequired": ["aadhaar", "bankAccount"],  // keys into documents.json
  "applySteps":        { "en": ["…"], "mr": ["…"] },

  // ---- copy & matching ----
  "short":   { "en": "…", "mr": "…" },  // card title
  "name":    { "en": "…", "mr": "…" },  // full official name
  "summary": { "en": "…", "mr": "…" },
  "eligibility": { "gender": ["female"], "ageBand": ["21to40"] },
  "tags": ["cash", "monthly", "women"]  // our own labels, for search later
}
```

`lastVerified`, `applicationDeadline` and `helpline` are **required keys even when null** —
so "nobody has checked this" and "there is no deadline" are decisions someone made, not
fields someone forgot.

## Documents

`documentsRequired` holds **keys**, not prose. Every key must exist in `documents.json`:

```jsonc
"incomeCertificate": {
  "en": "Income certificate",
  "mr": "उत्पन्नाचा दाखला",
  "help": {
    // What the paper is and where to get it, for someone who has never filled
    // a government form. If a term like "domicile certificate" is unavoidable,
    // this is where it gets explained.
    "en": "A paper from the Tehsil office stating what your family earns in a year…",
    "mr": "तुमच्या कुटुंबाचं वर्षाचं उत्पन्न किती आहे हे सांगणारा तहसील कार्यालयाचा कागद…"
  }
}
```

Keys rather than prose is what makes the checklist work: a user who ticks "I have my
income certificate" once has it counted for **every** scheme that asks for it, so the app
can say *you already have 4 of the 5 papers for this one*. Missing paperwork is the single
biggest reason people are turned away at the counter.

Reuse an existing key wherever the paper is the same — a new near-duplicate key silently
breaks that carry-over.

## The validator

`test/content_validator_test.dart` runs on every `flutter test` and **fails the build** on:

- a file whose name doesn't match the categories inside it
- a duplicate scheme id, an unknown key (catches `authorty` for `department`), a missing required key
- an unknown value for `status`, `chipColor`, `benefitType`, `applicationMode`
- an `officialUrl` that is missing or not `https://`
- a date that isn't `YYYY-MM-DD`, isn't real, or claims a verification **in the future**
- **any missing Marathi**, including an `applySteps` list whose `en` and `mr` have
  different lengths — that means a line was lost in translation
- a document name or explanation missing in either language
- a `documentsRequired` key that is not in `documents.json`, or listed twice
- an `eligibility` field or value that no question in `questions.json` can ever produce
- a `recurring` scheme with no amount, or a `cover`/`oneTime` scheme carrying `annualValueINR`

It also **prints** how many active schemes have `lastVerified: null` — a report, not a
failure, so the backlog stays visible instead of quietly becoming permanent.

## ⚠️ Before you launch — verify everything

The amounts and criteria in `schemes/` today are **indicative, carried over from the app's
first content build**. Every one of them currently has `lastVerified: null`, and the detail
screen says so to the user in plain words. Government scheme rules change by notification.

1. Verify each scheme against its `officialUrl`, then set `lastVerified` and rewrite `sourceNote`.
2. Anything you cannot confirm gets `"status": "unverified"` — **not a plausible-sounding guess.**
3. Keep MajhaLabh clearly **independent** — never a government logo, emblem, or a name that
   implies you are official.
4. Never add a field that asks for an Aadhaar number, bank details or an OTP. The app links
   out to the official portal for that.

Track all of this in `COVERAGE.md`.
