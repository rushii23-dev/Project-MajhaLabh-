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

### Style block — paste this in front of every one of the four

> Photorealistic documentary photograph, not an illustration and not a render. Shot on a
> full-frame camera with an 85mm f/2 lens at eye level, natural available light only,
> shallow but gentle depth of field, fine film grain, natural skin texture with visible
> pores and flyaway hair. Muted warm colour grade — cream, terracotta, sage green, dusty
> blue; no HDR, no heavy saturation, no orange-and-teal. Vertical 9:16 portrait, 1080×1920.
> Composition: the subject's eyes sit in the upper third of the frame; the bottom 45% of
> the frame is quiet and almost featureless — soft light, plain ground, out-of-focus
> background — with nothing the eye needs to read there. Leave 8% breathing room at all
> four edges; nothing important near an edge. Absolutely no text, lettering, numbers,
> signage, watermarks, logos or emblems anywhere in the image.

### Negative prompt — paste into the negative field for all four

> text, letters, words, numbers, signage, watermark, signature, logo, brand, government
> emblem, flag, poster, banner, extra fingers, deformed hands, extra limbs, plastic
> airbrushed skin, waxy face, doll eyes, HDR, oversaturated, neon colours, heavy vignette,
> studio backdrop, ring light, stock-photo staging, high-angle looking-down camera, torn
> or dirty clothing, smeared face, outstretched begging hands, sad pleading expression,
> crowd, clutter, busy background in the lower half, blurry face, cartoon, 3D render,
> illustration, anime

---

**1. Farmer** — `assets/intro/farmer.jpg` — slide: *"Ramesh farms two acres."*

> A middle-aged Indian man, roughly 45, standing at the edge of his own small cotton field
> in rural Maharashtra just after sunrise. Weathered, kind face; short greying moustache; a
> clean white cotton shirt with the sleeves rolled, and a folded cotton head-wrap. Calm,
> self-possessed expression, looking slightly off camera toward the light — the look of a
> man who knows his own land. Low golden sunlight rakes across him from the side; soft haze
> on the horizon behind. He fills the upper two-thirds of the frame from the chest up; below
> him the field falls away into open, out-of-focus green and gold with morning light and no
> readable detail. Greens and warm ochres dominate.

**2. Homemaker** — `assets/intro/homemaker.jpg` — slide: *"Sunita runs her home."*

> An Indian woman in her early thirties standing in the open doorway of a modest, well-kept
> village home in Maharashtra, one hand resting easily on the door frame. An ordinary cotton
> saree in a warm terracotta or soft coral tone, small everyday jewellery, hair tied back.
> Relaxed, quietly confident, a faint unforced smile, looking just past the camera. Warm
> late-afternoon sun falls across her face and the wall beside her. She sits in the upper
> two-thirds of the frame; the lower 45% is a plain sunlit plaster wall and swept floor —
> smooth, empty, softly shadowed. The home reads as cared-for, not poor and not staged.

**3. Student** — `assets/intro/student.jpg` — slide: *"Pooja is in college."*

> A young Indian woman of about nineteen standing on the path outside a small government
> college in Maharashtra, holding a notebook and a folder against her chest with both arms.
> A simple cotton salwar kameez in a muted dusty blue, a plain cloth bag on one shoulder,
> hair in a single braid. Thoughtful, hopeful, a little determined; looking slightly off
> camera, chin level. Soft overcast morning light, cool and even, no hard shadows. The plain
> college building and a tree dissolve into soft blur behind her. Her head and shoulders
> occupy the upper third; the lower 45% of the frame is quiet, out-of-focus pavement in flat
> grey-blue light. Cool blues and muted greens.

**4. Trust** — `assets/intro/trust.jpg` — slide: *"Free, private, and not the government."*

> A quiet still life, no face in frame: a pair of ordinary adult hands — clean, unmanicured,
> real skin texture — cupped around a plain dark smartphone, held at chest height. Warm soft
> daylight from a window on the left; plain cotton sleeves in cream or sage, a worn wooden
> table just visible below. The phone's screen is completely dark and switched off — no
> interface, no icons, no glow, no readable content of any kind, and no logo on the phone
> body. The hands sit in the upper half of the frame; the lower 45% is soft shadow and empty
> wood grain falling out of focus. Calm, private, unhurried; the mood of something held in
> confidence.

Note on the trust slide: **no text, no logos, and nothing resembling a government
emblem** — the whole point of that slide is that MajhaLabh is independent, and an image
that hints otherwise would undo it.
