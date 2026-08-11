# MajhaLabh — project brief for Claude

**What it is:** a free Flutter app that tells a person in Maharashtra which government
schemes they are actually eligible for, in Marathi or English.

**Who it is for:** ordinary Maharashtra residents — farmers, homemakers, students,
daily-wage workers, senior citizens, people with disabilities. Often low literacy,
often a cheap Android phone, often patchy network. Design for *them*, not for a
design-award screenshot.

**The stakes:** this app tells poor people they are owed money. If we show a scheme
that closed two years ago, or an amount that is wrong, someone walks to a government
office, waits half a day, and is turned away. Accuracy outranks everything else in
this document.

---

## Current state of the code (as of this brief)

Read these before changing anything:

| File | What it does |
| --- | --- |
| `lib/main.dart` | Loads JSON content, then shows `LanguageScreen` |
| `lib/app_state.dart` | Global `app` singleton (`ChangeNotifier`) — language, answers, eligibility engine |
| `lib/models.dart` | `Question`, `Option`, `Scheme` — parsed from the JSON |
| `lib/theme.dart` | `AppColors` (all `static const`), `AppText`, `buildTheme()` |
| `lib/widgets.dart` | `PillButton`, `LangToggle`, `PagePad` |
| `lib/screens/*.dart` | The 6 screens |
| `content/questions.json` | 7 onboarding questions, bilingual |
| `content/schemes.json` | **10** schemes, bilingual, with eligibility rules |
| `content/README.md` | The eligibility matching spec — keep it accurate |

**Current flow:** Language → Welcome → Onboarding (7 questions) → Reveal (total ₹/year)
→ Schemes list → Scheme detail.

**Things that are true today and constrain the work:**

- **Zero external packages.** Only `flutter` + `flutter_lints`. Adding a dependency is
  a real decision — justify it, don't reach for a package out of habit.
- **Nothing persists.** Close the app and every answer is gone. There is no storage
  layer at all.
- **Light mode only, and hardcoded.** `AppColors` members are `static const` and are
  referenced directly all over the widget tree (`color: AppColors.ink`). Dark mode is
  impossible without refactoring this first — see task 6.
- **No image assets.** The avatars on the welcome screen are drawn with `CustomPainter`.
- **Fonts are commented out** in `pubspec.yaml` (Fraunces + Mukta). Marathi renders in
  the system font today.
- **The eligibility engine is `AppState._matches`** — a straight AND across fields,
  OR within `situations`. It mirrors `content/README.md`. If you change one, change both.

---

## Hard rules

These are not preferences. Do not violate them, even if a task seems to ask for it.

1. **Never invent scheme data.** Not a name, not an amount, not an eligibility limit,
   not a deadline, not a URL. Every field comes from an official source or it does not
   ship. If you cannot verify something, mark it `"status": "unverified"` and leave it
   out of the user-facing list — do not guess and do not fill the gap with a
   plausible-sounding number.
2. **Every scheme carries its receipt.** `officialUrl`, `lastVerified` (ISO date),
   `sourceNote`. Shown on the detail screen, not buried.
3. **Estimates are labelled as estimates.** Where the payout varies (scholarships,
   subsidies), `annualValueIsEstimate: true` and the UI says "approx — verify on the
   official site."
4. **Stay visibly independent.** No government emblem, no Ashoka lion, no
   `.gov.in`-imitating branding, no wording that implies MajhaLabh is an official
   government product. It is a helper app that points at official portals.
5. **On-device by default.** Caste, income, disability, widowhood — this is sensitive
   personal data under the DPDP Act. Compute eligibility locally. Do not add analytics
   that carry answers off the phone. If a server ever becomes necessary, that is a
   conversation with the user first, not an implementation detail.
6. **Never ask for Aadhaar numbers, bank details, or OTPs.** The app links out to the
   official portal for that. An app that collects these trains people to be phished.
7. **Both languages, always.** Marathi (`mr`) is the primary language, English (`en`)
   is secondary. Any new string ships in both. Marathi is not an afterthought
   translation — a Marathi speaker should feel the app was written for them.
8. **No dark patterns.** No fake urgency, no invented "1,240 people near you claimed
   this", no engagement mechanics. The app succeeds when someone claims a benefit and
   leaves.

---

## The work

### 1. First-run trust journey (onboarding slideshow)

**Goal:** in the first 30 seconds, a first-time user understands *what this app does for
me* and *why I should trust it*.

- A skippable slideshow before the language screen or right after it. **Skip must be
  visible on every slide** — never trap someone in a tutorial.
- 3–4 slides, each one concrete about a real person's situation: a farmer, a homemaker,
  a student, an elderly parent. Show the person, name the benefit, keep the words short.
- Explicit trust beats: **free**, **your answers stay on your phone**, **we are not the
  government, we point you to it**, **takes 2 minutes**, **in Marathi**.
- Progress dots, swipeable, and a "Get started" on the last slide.
- Show it **once** — persist a `hasSeenIntro` flag. Reachable again from settings.
- The existing `WelcomeScreen` overlaps with this. Fold it into the slideshow rather
  than making the user pass through two intro screens.

**On the photos.** The ask is smiling real people — farmer, homemaker, student. Two
things must be handled before any image ships:

- **Licensing.** Do not pull images off a web search. Use properly licensed stock
  (Unsplash/Pexels licence, or purchased) or commission illustrations. Record the source
  and licence for each image in `content/credits.md`.
- **Dignity.** Avoid poverty-as-spectacle imagery. These are neighbours, not case
  studies. Warm, ordinary, everyday.

**Recommendation:** ship v1 with custom illustrations (extend the existing `CustomPainter`
approach or bundle SVG-style vector art). Illustrations are lighter in the APK, carry no
licensing risk, scale to every screen density, and dodge the "which real person's face
represents 'poor farmer'" problem entirely. Swap in photography later if the user wants it.

### 2. Animation — warm, not flashy

The bar: an animation either **explains something** or **rewards something**. If it does
neither, cut it.

Where they earn their place:
- Screen transitions — gentle slide/fade, ~250–300ms. Not the default Material push.
- The reveal number counting up (`RevealScreen` already has an `AnimationController`).
- Scheme cards staggering in as the list appears (~40ms apart, stop after the first ~6).
- Option tiles giving a small press response in onboarding.
- Progress bar filling smoothly between questions.
- One genuinely delightful moment on the reveal — this is the emotional peak of the app.

Rules:
- Nothing longer than 400ms. Nothing that blocks a tap.
- Respect `MediaQuery.disableAnimations` / reduce-motion.
- Test on a low-end Android device. If it drops frames on a ₹8,000 phone, it is wrong.
- Prefer implicit animations (`AnimatedContainer`, `TweenAnimationBuilder`) over
  hand-rolled controllers where they suffice.

### 3. Scheme coverage — every live Maharashtra scheme

**Target:** every currently-running scheme available to a Maharashtra resident, across
every age group and every social category. That includes central schemes a Maharashtra
resident can claim (PM-KISAN, Ayushman Bharat, etc.), not only state ones. Realistically
this is 150–250+ schemes, versus the 10 in the file today.

**Approach:**

- **Split the content.** `content/schemes.json` will not survive at this size. Move to
  `content/schemes/` with one file per category (`women.json`, `farmers.json`,
  `students.json`, `seniors.json`, `disability.json`, `health.json`, `housing.json`,
  `employment.json`, `caste-specific.json`, `children.json`). Update the loader to merge them.
- **Extend the scheme schema** with: `status` (`active` | `closed` | `unverified`),
  `lastVerified`, `applicationDeadline` (nullable), `documentsRequired[]`,
  `applicationMode` (`online` | `offline` | `both`), `department`, `helpline`,
  `sourceNote`, and `tags[]`.
- **Filter at load.** Only `status: "active"` reaches the user. This is the mechanism
  that satisfies "don't show schemes that aren't running" — enforce it in `AppState.load()`
  so it cannot be forgotten per-screen.
- **Add a validator.** A test in `test/` that fails the build if any scheme is missing
  `officialUrl`, `lastVerified`, or a Marathi translation, or has an unknown
  eligibility field. Cheap to write, catches the errors that hurt people.
- **Grow the questions too.** 7 questions cannot separate 200 schemes. Likely additions:
  district/rural-urban, education level, marital status, number of children, ration card
  type (APL/BPL/Antyodaya), employment sector, house ownership, bank account status.
  Keep the *asked* flow short — ask the minimum up front, then let the user optionally
  refine to unlock more matches. Do not turn onboarding into a 20-question form.

**Sourcing.** Work from official sources: `maharashtra.gov.in`, `mahadbt.maharashtra.gov.in`,
`aaplesarkar.mahaonline.gov.in`, `myscheme.gov.in`, and individual department portals.
Add schemes in verified batches with a `lastVerified` date. **A batch of 20 verified
schemes is worth more than 200 half-remembered ones.** Track progress in
`content/COVERAGE.md` — what is done, what is pending, what needs re-verification.

### 4 & 5. Design and clarity

**Keep the existing visual identity** — cream paper, ink text, soft coral/sage/blue
gradients. It is warm and distinctive and it suits the audience. Do not replace it with
generic Material blue. Refine, don't restart.

Directions worth taking:
- A real home screen (the app currently has no hub to return to).
- Category browsing, not only the eligibility funnel — people want to look around.
- Search.
- Better scheme cards: benefit amount as the loudest element, a status pill, deadline
  when there is one.
- Empty states and error states that suggest what to do next.
- Bottom navigation once there are more than ~3 destinations.

**Clarity requirements — a scheme detail screen must answer all of these:**

1. What do I get? (amount, in words and figures)
2. Am I eligible? (each criterion, with a tick or cross **against this user's answers**)
3. What papers do I need? (checklist)
4. How do I apply? (numbered steps, online or which office)
5. Where do I apply? (link, and the offline alternative)
6. By when? (deadline, or "ongoing")
7. Who runs it? (department + helpline)
8. How do I know this is real? (official link + last-verified date)

Write for someone who has never filled a government form. Short sentences. No jargon —
if a term like "domicile certificate" is unavoidable, explain it inline.

**Accessibility is not optional here.** Minimum 16sp body text, respect system text
scaling up to 200% without breaking layout, 4.5:1 contrast minimum, 48dp tap targets,
semantic labels on every icon button.

### 6. Dark and light mode

**This needs a refactor first, and that refactor is the actual task.**

`AppColors` is a bag of `static const` colours read directly by widgets, so nothing can
respond to a theme change. Do this in order:

1. Define the colour set as a `ThemeExtension<AppColorsExt>` with light and dark
   instances, or move colours onto `ColorScheme` and a small extension.
2. Add a helper (e.g. `AppColors.of(context)`) and migrate every direct
   `AppColors.x` reference in `lib/screens/` and `lib/widgets.dart` to it.
3. Add `themeMode` to `AppState`, persist it, wire `MaterialApp.darkTheme`.
4. Offer three options: **Light / Dark / System**.

Dark mode is a *translation* of the identity, not an inversion. Warm dark browns and
deep charcoals — never pure `#000000` with pure `#FFFFFF` text. Keep the coral/sage/blue
accents recognisable, desaturated enough not to glow. Re-check contrast in both themes.

### 7. User profile and shortlist

Needs persistence, which the app does not have. **Add `shared_preferences`** — it is the
smallest dependency that solves this, and answers must never leave the device.

Build:
- A profile screen showing the user's answers, each editable, with eligibility
  recomputing on change.
- **Save / shortlist** — a bookmark on every scheme card and detail screen, with a
  "Saved" list. This is the headline ask.
- Application status per scheme: `interested` → `applied` → `received` (or `rejected`),
  set manually by the user.
- Multiple profiles — "check for my mother", "check for my son". A single phone in a
  household often serves the whole family. Worth designing for from the start.
- Total value of saved schemes.
- A clear "delete all my data" control. Under DPDP that is a right, and it also builds
  the trust task 1 is trying to earn.

Persist: language, theme, `hasSeenIntro`, profile answers, shortlist, application
statuses. Version the stored shape so a future schema change doesn't crash returning users.

---

## 8. Feature ideas worth considering

Ranked by how much they would help the actual user.

**High value**

1. **Document checklist** — "you need: Aadhaar, income certificate, caste certificate,
   domicile, bank passbook." Missing paperwork is the single biggest reason people fail
   at the counter. Add a per-document "I have this" tick that carries across schemes,
   so the app can say *you already have 4 of the 5 papers for this one*.
2. **Read-aloud / voice** — a large share of the target users read slowly or not at all.
   Marathi text-to-speech on scheme summaries would open the app to people currently
   locked out of it. Arguably the highest-impact feature on this list.
3. **Offline-first** — content is already bundled JSON, so most of the app works offline
   today. Make that explicit and make sure nothing breaks without a network.
4. **Share to WhatsApp** — how information actually travels in Maharashtra. Share a
   scheme as a Marathi card image or text. (`AppColors.whatsapp` already exists — this
   was planned.)
5. **Deadline reminders** — local notifications before an application window closes.
6. **Nearest help centre** — Setu / CSC / Aaple Sarkar / Anganwadi locator by district,
   for people who cannot apply online. Ships as bundled data, no live API needed.
7. **"Why not eligible"** — when someone narrowly misses ("your income is above the
   ₹2.5 lakh limit"), say so. Transparency builds trust, and criteria change.

**Medium value**

8. **Scheme updates feed** — what launched, changed, or closed this month.
9. **Application tracker** — record application ID and date, nudge to check status.
10. **Helper mode** — for ASHA workers, Anganwadi sevikas, and gram panchayat staff who
    would check on behalf of many people. Quick profile switching, print/share results.
11. **Simple/large mode** — bigger text, fewer elements, for elderly users.
12. **Grievance info** — helpline numbers and escalation path per department.
13. **Success stories** — real, consented, verified. Not testimonials-as-marketing.
14. **Report an error** — let users flag a wrong amount or a dead link. Free QA from
    the people who find out the hard way.

**Later**

15. District-specific schemes (local body schemes vary a lot).
16. Hindi as a third language — many migrant workers in Maharashtra.
17. Form-filling guidance — annotated walkthroughs of the actual portal forms.
18. Eligibility calculator for schemes with sliding-scale benefits.
19. A companion web version (the `web/` folder already exists).

---

## Working agreements

- **Read before you write.** The codebase is small; read the relevant files fully.
- **Match the existing style.** Comment density, naming, widget composition — the code
  has a voice, keep it. Comments in this project explain *why*, not *what*.
- **Content changes need no code changes.** Adding a scheme = editing JSON. Preserve
  that property; it is what makes this maintainable.
- **Keep `content/README.md` in sync** with the engine in `app_state.dart`.
- **`flutter analyze` must be clean.** Run it before saying you are done.
- **Test on a small screen** (360×640) and at 200% text scale.
- **Don't add dependencies casually.** Justify each one.
- **Big changes: plan first, then build.** Refactors like the theme migration touch
  every file — outline the steps before editing.
- **Say what is unverified.** If a scheme's details could not be confirmed, say so
  plainly rather than shipping a confident guess.

## Commands

```bash
flutter pub get
flutter run
flutter analyze
flutter test
```
