# Picture cards: style and prompt pack

The real picture cards that replace the drawn placeholders. Decision: D26 in
`docs/DECISIONS.md`. Made by Nabarun in the home lab with ComfyUI and
FLUX.1 [schnell]. Every card is checked by hand before it ships.

- `cards.json`: the locked style, the settings and one entry for each of the
  108 launch verses (subject, framing, key colour, short title).
- `../../tools/cards/flux_schnell_api.json`: the ComfyUI workflow (API format).
- `../../tools/cards/queue_cards.py`: sends the prompts to your local ComfyUI.

## 1. Why one locked style

Every card uses the same style text, word for word, the same settings and the
same style LoRA. Only the subject changes. That keeps all 108 (later 700)
cards looking like one picture book, while each subject stays clearly
different, which is what makes them memorable (picture superiority effect:
pictures help memory only when they look distinct).

How a prompt is built (always in this order):

    subject + framing + key colour + people rule (if people) + style

| Part | Changes per card? | Purpose |
|---|---|---|
| Subject | yes | the Gita's own image, or a clear symbol |
| Framing | one of 10 | wide, close-up, still life, top-down, ... so layouts differ |
| Key colour | one of 5 | which palette colour leads, so neighbours differ |
| People rule | only on cards with `people: true` | silhouettes or from behind, no faces (on other cards it invites unwanted people in) |
| Style | never | medium, palette, light, mood, shape |

## 2. The style (locked 9 Dec 2026: muted halftone)

Nabarun compared gouache and muted halftone side by side in the real app
screens and chose halftone: quieter, timeless, and it lets the verse text lead.

> Muted risograph print with a soft halftone dot texture: three faded ink
> layers of dusty teal, muted saffron and soft ochre on warm off-white paper,
> slight ink misregistration, flat simple shapes and no outlines. Hazy, quiet,
> ethereal and timeless mood, like an old print faded by time. Soft diffused
> light. One clear main subject in the centre, large and easy to read even
> when small, with calm empty space around it, kept within a wide band across
> the middle of the picture so the top and bottom can be cropped. Wide
> landscape picture.

Inks (close to the app's own colours in `lib/theme.dart`, faded):

| Ink | Approx. hex | Use |
|---|---|---|
| Dusty teal | `#4F7A7A` | water, sky, shadow |
| Muted saffron | `#D9A24A` | light, fire, focus |
| Soft ochre | `#B98A4E` | earth, clay, wood |
| Off-white paper | `#F1E9D6` | ground, empty space |

The lead colour per card (`key`) now picks which ink leads. Samples:
`picture-cards/samples-round2/` and `picture-cards/ui-preview/` in project files.

## 3. Settings (locked)

| Setting | Value | Why |
|---|---|---|
| Model | `flux1-schnell.safetensors` | Apache 2.0, commercial use allowed. Never FLUX.1 [dev] (non-commercial). |
| Text encoders | `t5xxl_fp8_e4m3fn` + `clip_l` | fp16 T5 is a little better if you have the VRAM |
| Size | 1408 x 704 (2:1) | about 1 megapixel; crops cleanly to the app's 150 px verse card and 90 px Today strip |
| Steps | 4 | what schnell is distilled for |
| CFG | 1.0 | schnell is guidance-distilled |
| Sampler / scheduler | euler / simple | ComfyUI's standard for schnell |
| Seed | chapter x 1000 + verse x 10 + k (k = 0 to 3) | any card can be re-made exactly |
| LoRA | `shashwat-style.safetensors`, strength 0.8 | once trained (section 5) |
| Export | WebP, quality 80, about 150 KB | 700 cards about 105 MB, downloaded per chapter |

App picture slots, measured from the code on 9 Dec 2026 (fixed height, full
width): verse screen 150 px (2.2:1 to 2.5:1 on phones), Today card 90 px
(3.6:1 to 4.2:1), Simple view 72 to 110 px (2.9:1 to 4.4:1), tablets much
wider. Thin strips cut the subject (see samples-round2/crops.jpg in project
files), so the proposal is for the app to show pictures at a fixed 2:1 with a
width cap on tablets. Until then the style text keeps the subject in a wide
band across the middle.

### No negative prompt (on purpose)

At CFG 1.0 ComfyUI does not use the negative prompt at all, and raising CFG
to make it work doubles the time and spoils schnell's look. So the prompt
says what we want, in positive words, and the hand check below catches the
rest. Don't add "no text" or "no face" words to the subject: naming a thing
tends to draw it.

## 4. Making the cards (ComfyUI)

1. Put the files in place: `models/diffusion_models/flux1-schnell.safetensors`,
   `models/text_encoders/t5xxl_fp8_e4m3fn.safetensors` and `clip_l.safetensors`,
   `models/vae/ae.safetensors`, and later `models/loras/shashwat-style.safetensors`.
2. Start ComfyUI, then from the repo folder:

       python tools/cards/queue_cards.py --no-lora 2.58 6.19 2.22 13.16
       python tools/cards/queue_cards.py              # all 108, 4 seeds each, with the LoRA

3. Pick the best of the 4 seeds for each verse, run the hand check, export
   WebP and name it `<chapter>.<verse>.webp` (for example `2.58.webp`).

Running cost: none. Everything runs on the home GPU (electricity only).
432 images at 4 steps is roughly an hour on a 24 GB card; slower on smaller
cards with fp8.

## 5. The style LoRA (cheapest route)

Start without a LoRA; the locked style text alone gets close. Add the LoRA
once the pilot shows drift across cards.

1. Generate the pilot without a LoRA: the 7 Gita images (2.22, 2.58, 2.70,
   3.38, 5.10, 6.19, 15.1) plus about 15 more, 4 seeds each.
2. Pick the 20 to 25 images that best match the style and each other (same
   paper, same palette, same light). Different subjects, same look.
3. Caption each with its subject only, plus the trigger word `shashwatcard`
   (the style is what the LoRA should learn, so leave it out of captions).
4. Train with ostris ai-toolkit (MIT licence), example config
   `train_lora_flux_schnell_24gb.yaml`. It uses the FLUX.1 schnell training
   adapter (Apache 2.0), which is needed only while training. About 1,500 to
   2,000 steps, rank 16. Needs roughly a 24 GB GPU.
5. Add `shashwatcard` to the start of the style text and set LoRA strength 0.8.

Don't download a ready-made style LoRA from Civitai or similar: most are
trained on FLUX.1 [dev], whose non-commercial licence would follow the cards.
A LoRA trained by us on our own schnell images stays clean.

## 5b. Prompt rules learned in the 9 Dec tests

- Describe only what should be visible. Never name a part that must be
  hidden: "head and legs pulled inside" draws a head and legs. 2.58 works as
  "a closed tortoise shell resting on a flat stone, its rim pressed flat
  against the stone all round, the front opening only a thin dark slit".
- Edit models take comparisons literally ("like a closed box" drew a box).
- The words "print" or "poster" make Qwen add a paper border and a fake
  pencil signature. Ask for full-bleed artwork with a risograph halftone
  texture, and crop any border before export.
- The "people" line invites people into scenes that have none; add it only
  where the subject has people.

## 6. Hand check (every card)

Reject the card if any of these is true:

- Any letters, words, numbers or a signature appear.
- Any face is visible, or Krishna is shown as a person (only flute, peacock
  feather, chariot, conch, or a silhouette).
- Extra or broken hands, fingers or animal legs; melted objects.
- The subject is not clear at phone size (look at it 3 cm wide).
- It looks like another card already accepted (compare side by side by chapter).
- The style drifts: shiny 3D, photo look, heavy outlines, neon colours.
- Anything that could hurt a tradition: wrong sacred objects, broken idols,
  feet toward an altar, footwear in a shrine.

## 7. Rules carried over

- The Gita's own images first: 2.22 clothes, 2.58 tortoise, 2.70 ocean,
  3.38 smoke and mirror, 5.10 lotus leaf, 6.19 lamp, 15.1 inverted tree.
  Others the Gita names itself are used too: 7.7 pearls on a string,
  11.29 moths and flame, 13.16 one in many, 13.33 one sun, 15.8 wind and scent.
- Symbols for abstract verses; a battlefield map for chapter 1 (1.1).
- Each card must look distinct; `framing` and `key` are spread so that
  neighbouring verses differ in layout and colour.
- Card titles in `cards.json` are draft English for the app (alt text and
  the card back); Hindi and Bengali come later, with the scholar's review.
