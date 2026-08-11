# Intro artwork — slots, rules, and prompts

The four intro slides are **full-bleed**: the picture runs to every edge, a dark scrim
sits over it, and the headline and body sit on the scrim. Until real artwork lands, each
slide paints its own scene (`_ScenePainter` in `lib/screens/intro_screen.dart`) so the
screen is finished either way.

## How to drop images in

1. Put the files in `assets/intro/`.
2. Uncomment the `assets/intro/` line in `pubspec.yaml`.
3. Set `image:` on the matching slide in `lib/screens/intro_screen.dart` — the line is
   already there, commented with the filename it expects.
4. Fill in the table below. **A row with no licence recorded does not ship.**

| Slide | File | Source | Licence | Added |
| --- | --- | --- | --- | --- |
| Farmer | `assets/intro/farmer.jpg` | — | — | — |
| Homemaker | `assets/intro/homemaker.jpg` | — | — | — |
| Student | `assets/intro/student.jpg` | — | — | — |
| Trust | `assets/intro/trust.jpg` | — | — | — |

## Specs

- **Portrait, 1080×1920**, JPEG, quality ~80. Target under 250 KB each; the whole set
  should not add more than about 1 MB to the APK.
- Compose for the scrim: keep the **bottom 45% visually quiet** — sky, field, wall,
  blur — because the words sit there. Put the face in the **upper third**.
- The image is scaled 8% over eight seconds (a slow Ken Burns push from the bottom), so
  leave a little margin at the edges you care about.
- Warm daylight. The app's palette is cream, coral, sage and a muted blue; pick images
  that sit beside those rather than fight them.

## Two rules that are not negotiable

**Licensing.** Do not pull images off a web search. Use properly licensed stock
(Unsplash/Pexels licence, or purchased), commission the work, or generate it — and record
which, per row, above. For generated images, name the tool and the date in the Source
column; some tools place conditions on commercial use, and this app will be on a store.

**Dignity.** These are neighbours, not case studies. No poverty-as-spectacle: no torn
clothing as a prop, no dirt-smeared faces, no pitying downward camera angle, no hands
held out. Warm, ordinary, everyday, and shot at eye level. The person should look like
someone who would be irritated to find out they were owed money nobody told them about —
because that is exactly who they are.

## Prompts

Written for a photorealistic generator. Adjust freely; keep the framing notes, since the
layout depends on them.

**Farmer** — `assets/intro/farmer.jpg`
> Cinematic portrait of a middle-aged Indian farmer standing at the edge of a small
> cotton field in rural Maharashtra, early morning golden light, wearing a clean white
> shirt and a cotton head-wrap, calm confident expression looking slightly off camera,
> shot at eye level on an 85mm lens, shallow depth of field, soft haze on the horizon.
> Vertical 9:16. Subject's head in the upper third; the lower 45% is open field and soft
> light with no detail. Warm, natural, documentary — not staged, not sentimental.

**Homemaker** — `assets/intro/homemaker.jpg`
> Cinematic portrait of an Indian woman in her thirties standing in the doorway of a
> modest, well-kept home in a Maharashtra village, warm late-afternoon light falling
> across her, wearing an ordinary cotton saree, relaxed and self-possessed, faint smile,
> eye-level 85mm lens, shallow depth of field. Vertical 9:16. Head in the upper third;
> the lower 45% is a plain sunlit wall and floor. Warm and everyday — dignified, not
> posed, not pitying.

**Student** — `assets/intro/student.jpg`
> Cinematic portrait of a young Indian woman, about nineteen, standing outside a small
> government college in Maharashtra with a notebook held against her, soft overcast
> morning light, simple salwar kameez, thoughtful and hopeful expression, eye-level 85mm
> lens, shallow depth of field, college building softly blurred behind her. Vertical 9:16.
> Head in the upper third; the lower 45% is quiet blurred pavement. Natural and ordinary.

**Trust** — `assets/intro/trust.jpg`
> Cinematic still life: a pair of hands holding a simple smartphone, warm indoor light
> from a window, plain cotton clothing and a wooden table just visible, shallow depth of
> field, no screen content readable, no logos, no text anywhere in the image. Vertical
> 9:16. Hands in the upper half; the lower 45% is soft shadow and empty table. Calm,
> quiet, private.

Note on the trust slide: **no text, no logos, and nothing resembling a government
emblem** — the whole point of that slide is that MajhaLabh is independent, and an image
that hints otherwise would undo it.
