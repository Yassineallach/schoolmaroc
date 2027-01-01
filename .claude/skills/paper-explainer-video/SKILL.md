---
name: paper-explainer-video
description: Build a YouTube educational explainer video (book summary, history, science, biography) from the user's narration clips and transcript, in the style the user picks at the start (it always shows a picture menu and asks first) - charcoal and chalk, woodcut print, hand-coloured engraving, blue watercolour, an infinite-canvas board drawn by one pen, a red storybook, or a Vox-style paper collage. Use when the user wants an explainer or summary video made from voice-over audio. It covers the storyboard, a visual identity art-directed for each topic (colour roles, textures, type, image treatment, mood arc), varied scene environments and compositions, a per-episode animated background theme, reference-image asset prompts, clean cut-outs, physical scrapbook animations (photo drops, page flips, unfolding documents, tear reveals, stamps, camera zooms into images) synced to the spoken word, contact-sheet QC, an original score composed in code, a full-quality 1080p render done by Claude in the session (films of 40 minutes and more included) and the upload to the user's YouTube channel. Triggers include "make a video like the Red Rising one", "infinite canvas / board / drawn video like L'histoire du sel", "explainer video from my narration", "paper collage / Vox style video", "book summary video", "like Les Aïnous / Samouraïs", "blue watercolour film", "charcoal / woodcut / engraving style", "upload the film to my channel".
---

# Paper-collage explainer video

Made for the *Red Rising* explainer (7:38, 8 acts, 26 narration clips), then upgraded on
*A Brief History of Time* (4:19, 6 acts, 15 clips) into a fully art-directed motion system.
The same pipeline works for any narrated explainer.

**What the output looks like:**

- a **visual identity art-directed for the topic**: the engine reads the transcript and builds
  colours (17 roles + chart series), paper texture, image treatment, typefaces and preferred
  scenes from ten identities, their variants, the region, the period and the tone, so a WWII
  film, a dark manga and a film on AI look nothing alike (`identities.py`, `palette.py`);
- **every scene its own editorial page**: archive paper, dark grounds, full-bleed images,
  split screens, full-screen type, infographic grids, halftone panels, solid colour, chosen
  per sentence and never repeated back to back, with moods that tone scenes inside the
  identity (`scenes.py`);
- an **animated editorial background** per episode, used as one of those grounds: paper with
  grain, large flat textured shapes anchored to the corners, translucent bands, lines and arcs
  that extend and retract, dot grids that breathe, an open centre (`themes.py`);
- photographs and painted plates as **torn prints**, documents, newspaper clippings and
  cut-outs that behave like **physical paper**: they drop, slide with friction, unfold, flip,
  stack, tear and get stamped (`presets.py`);
- a **virtual camera** with three-depth parallax, push-ins and zooms into a single image;
- **word-synced typography**: words rise from their own slot as they are spoken, red labels
  sweep in, marker circles and underlines draw on;
- **torn-paper transitions** between shots, never crossfades;
- every reveal, camera move and cut lands on the spoken word.
- **real images first**: museum objects, excavation and archive photographs from Wikimedia Commons, credited, with generated drawings only for what was never photographed;
- **no empty screens**: something is on screen from the first frame of every shot (`check_empty.py`);
- **made by an editor, not a template**: a hook in the first seconds, images that speak without labels, varied rhythm, restraint in effects, a music bed, honest captions (see "Craft" below, `check_pacing.py`, `music.py`).

**Defaults:** 1920×1080, 30 fps, H.264. The final render uses CRF 12.

## Project layout

Keep everything in one folder; the scripts run from inside it, or set `VOX_PROJECT`.

```
project/
  audio/1.wav 1.txt 2.wav 2.txt ...   narration clips plus the exact transcript of each
  assets/                             APPROVED, leftover-checked images only
  episode.json                        {"subject": "...", "theme": "cosmic_atlas"}  one-line topic + background theme;
                                      "palette" defaults to "auto" (identity from the topic), or name one
  timing/words.json, words.txt        created automatically as each act is built
  act1.py act2.py ...                 one file per act (copy templates/act_template.py)
  out/                                renders
```

Install: `pip install pillow numpy scipy faster-whisper cairosvg`, plus `ffmpeg` on PATH.

`SK` below means this skill's folder, e.g. `.claude/skills/paper-explainer-video`.

**Worked example** (`SK/examples`): the six approved acts of *A Brief History of Time* (4:19), with their `episode.json`, and the first approved acts of *Histoire des armes* (5:34, French narration, real images from Commons, the astrolabe background), the reference for history films. Read the act closest to the beat you are building:

| File | Shows |
|---|---|
| `brief_history_act1.py` | mask reveal opening, unfold + zoom into a chart, tear reveal of a person, clipping + stamp; manual monitor beeps |
| `brief_history_act2.py` | equations struck out, a book stack halving, portraits stacked on a timeline, zoom into a plate, dots expanding then rewinding to a point |
| `brief_history_act3.py` | a card torn in two, a bending grid with a planet, an atom dissolving into a cloud, two cards colliding, plate → plate `flip`, event horizon circled after `zoom_to` |
| `brief_history_act4.py` | glow + particles + shrinking disc, diagnosis unfold, shapes `assemble`, letter-card highlight, young → old photo `flip` beside a word screen |
| `brief_history_act5.py` | a cup sliding off a table and shattering, `assemble` then `reverse` + NEVER SEEN stamp, a card flipped on its head, globe with marker arrow and loop |
| `histoire_armes_act1.py` | *Histoire des armes* (French narration, history identity, astrolabe background, real Commons photos): mask reveal of a real site photo + name card, strikes on spoken words, full-bleed excavation photo, a spear strip cut from a photo with a measuring line, term card, timeline on archive, distance diagram, a row of real objects for "succession" |
| `histoire_armes_act2.py` | the user's ChatGPT ink drawing printed on the parchment (`cutout.ink_image`), a camera move into that plate instead of a diagram, wood breaking apart beside a stone that stays, map zoom to a town, a number struck and corrected, a public-domain engraving as an ink cut-out, a real object with its detail circled |
| `histoire_armes_*.json` | that film's `episode.json`, Commons `sources.json` and `picks.json` |
| `grands_nombres_act0.py` | *Les très grands nombres* (French, philosophy identity, `carnet` background): the channel intro as act 0 (`brand_intro`), its glide exit onto act 1's first frame |
| `grands_nombres_act1.py` | the user's engraving-style drawings for a legend with no historical picture (`cutout.ink_image`, labelled placeholder until uploaded), the chessboard motif with grains landing on spoken words, a camera hold on a detail of a drawing |
| `grands_nombres_act6.py` | the returning motif (Gamow's struck card, the chessboard) closing the film, a 3 s hold, then `brand.outro_scene` appended as the last shot |
| `grands_nombres_PROMPTS.md`, `grands_nombres_episode.json` | that film's drawing prompts (style reference cropped from its own 1884 engraving) and its `episode.json` with the brand overrides |
| `sel_board.py`, `sel_plates.py`, `sel_make_maps.py`, `sel_act1.py`, `sel_act5.py`, `sel_PROMPTS.md`, `sel_style_reference.png` | *L'histoire du sel*: the infinite-canvas board (section 19): pen-drawn ChatGPT ink sketches, handwritten words, scratch sound, one drawing per view, code-drawn maps, the slow move in on the last drawing |
| `traite_board.py`, `traite_plates.py`, `traite_ta.py`, `traite_act1_directed.py` | **the current board engine — copy these for every board film**: *La traite atlantique*, the directed camera (`Camera`, one eased move per sentence), hand-placed composition with varied sizes, parallax depth, words placed by meaning, per-act mood, the red storybook mode. `traite_act1_directed.py` is the model act |
| `himiko_board.py`, `himiko_plates.py`, `himiko_marker.py`, `himiko_marker_tools.py` (grid, regions, sheet, audit, compare), `himiko_act4.py`, `himiko_PROMPTS.md`, `himiko_episode.json` | **the newest board engine** (*Himiko, la reine chamane du Japon*, French, Nov 2026): the traite engine plus the illustrator's pen order, the light parchment (`VOX_PAPER_LIGHT`), the one-accent sun motif (`board.sun`), and the felt-tip marker colouring laid in code after the pen (section 21). `himiko_act4.py` is the model act: directed camera, words by meaning, the sun drawn on its word, `MK.colour` on every drawing |
| `anunnaki_marker.py`, `anunnaki_colour_import.py`, `anunnaki_splat.py`, `anunnaki_splat_demo.py`, `anunnaki_aquarelle.py`, `anunnaki_aquarelle_import.py` | the marker with the user's own colours (`assets/colour/`, section 21), the tool that turns a coloured drawing into the pen's lines, the ink-splatter colouring, one behaviour per take of the user's footage, its demo reel, and the blue watercolour drawing style with its import tool (section 21) |
| `anunnaki_board.py`, `anunnaki_act2.py` | the board with the star dingir motif (`star()`), and an act built from the user's coloured images with the motif pressed on its word |
| `anunnaki_act1.py` | **the model for the camera's direction** (*Les Anunnaki*, act 1): the Himiko two-row spread, rightward travel, vertical moves only on a motivated word, pans and pushes, maps coloured with `MK.colour` |
| `traite_act4.py`, `traite_layout_options.py` | an older stop-to-stop act and the layout previews (only if the user asks for the stop-to-stop camera) |
| `storybook_red_board.py`, `storybook_anim_test.py`, `storybook_PROMPTS.md`, `storybook_style_reference.png` | the red storybook style (section 20): the red board drawn in code, the entrance test reel, the user's master prompt |
| `ainu_act1.py`, `ainu_soak.py`, `ainu_make_maps.py`, `ainu_ta.py` (`fit`), `ainu_plan_map.py`, `ainu_plan_act11.py`, `ainu_himiko_spread.py` | *Les Aïnous* (section 22): no pen, paintings and words soak into the board, full-frame paintings, watercolour maps painted in code; `ainu_ta.fit` keeps each painting whole in the frame, `ainu_plan_map.py` draws a planned act under Himiko act 1's for the user; `ainu_himiko_spread.py` copies Himiko act 1's spread for any number of paintings |
| `samurai_act29.py`, `samurai_board.py`, `samurai_soak.py`, `samurai_separate.py`, `samurai_plan_act29.py`, `samurai_music_score.py`, `samurai_film_score.py`, `samurai_card_check.py`, `samurai_one_blue.py`, `samurai_fix_names.py`, `samurai_youtube_page.py`, `samurai_PROMPTS.md` | **the model for a long watercolour film** (*Samouraïs*, 42:48, section 23): nib-written words, paintings kept apart, chapter cards with their music, the whole film's score, the YouTube page |
| `oni_act2.py` to `oni_act4.py`, `oni_act5_outro.py`, `oni_board.py`, `oni_shadow.py`, `oni_brushfont.py`, `oni_film_score.py`, `oni_fix_act3.py`, `oni_fix_act4.py`, `oni_plan_act2.py`, `oni_prompts_act2.py`, `oni_thumbnail.py` | *Les oni*: living paintings, still camera, brush lettering, score, thumbnail (sections 25, 27, 28): the model for the next watercolour films |
| `charcoal_film/` | **the model for a charcoal film** (*Les oni*, 5:04, section 30): `film.py` and `act1.py` (the drawing tools), `film_sound.py` (the noises), acts 1 to 5 with their sounds, `outro_art.py`, `endscreen.py`, `final.py` (whole-film mix and join), `thumbnail.py`, `PROMPTS_FILM.md` (45 prompts with their movement). `act4.py` is the model act |
| `brief_history_act6.py` | typed title struck and corrected, a counter, stacked covers, `page_flip` with a bookmark, crowd + unfold, end title held over the last plate |

`demo_presets.py`, `demo_annotate.py`, `demo_toolkit.py`, `demo_typo.py` and `demo_scenes.py` render numbered reels of the presets, the annotations, the storytelling toolkit (maps, timeline, charts, objects, camera, transitions), the typography system and the scene environments on a project's own assets. Show one to the user when they ask what the animations look like. `demo_palettes.py <out_dir>` (or `scripts/identity_board.py --all`) renders the visual identity guide: a page per identity, an overview, and identities derived from sample topics.

**Engine files** (all in `SK/scripts`):

| File | What it holds |
|---|---|
| `vox.py` | fonts, base colours (from the identity), word timing (`make_cue`), documents, marker lines, audio mastering, render |
| `style.py` | `Shot` layers, camera and parallax, torn transitions, `words`, `tag`, `underline`, `kicker` |
| `presets.py` | the 12 physical paper animations and item builders (prints, clippings, text, SVG) |
| `annotate.py` | editorial annotations: marker sweeps, underlines, rings, boxes, strikes, emphasis, arrows, spotlight, loupe, marks, brackets, connectors, charts |
| `transitions.py` | special cuts: page turn, circle, shape wipe, zoom-through, collage (the torn wipes stay in `style.py`) |
| `maps.py` | animated maps from bundled Natural Earth data (`assets/geo`): zooms, routes, pins, borders, map cards |
| `timeline.py` | timelines: axis, dated events, eras, a sliding date marker, rolling year counter |
| `charts.py` | line charts, comparisons, unit grids, counters, flow diagrams, size comparisons |
| `objects.py` | newspapers, letters, envelopes, polaroids, sticky notes, tape, push pins, spin-in |
| `typo.py` | editorial typography: a 10-role hierarchy (English + Arabic), 12 kinetic animations, newspaper / big-number / term / name compositions |
| `identities.py` | design tokens of the ten visual identities (17 HEX colour roles, chart series, texture, image treatment, type, scene preferences, variants) plus regions and periods |
| `palette.py` | the identity engine: topic analysis, identity derivation, contrast repair, image treatment, scene moods |
| `identity_board.py` | the visual identity guide: a page per identity, an overview, and a board of identities derived from sample topics |
| `scenes.py` | scene environments (theme, paper, cream, charcoal, solid accent, halftone, archive, geometric, grid, full-bleed) and compositions (full-bleed, split screen, full-screen type, panel grid, letterbox, thirds) |
| `storyboard.py` | narration analysis: the episode identity and why, then purpose, mood, environment, technique, weight, cue, cut and typographic moment for every sentence |
| `themes.py` | per-episode background themes, all in the editorial design language (each maps to an identity family) |
| `bg_motion.py` | the original editorial background, and theme selection from `episode.json` (none named: the identity's default, e.g. history → `astrolabe`) |
| `commons.py` | real images from Wikimedia Commons: search per slot with contact sheets, download with credits, a table of links for the user to download by hand |
| `check_pacing.py` | the pacing and variety check: shot lengths and their spread, repeated environments and cuts, how many shots carry text, text-heavy frames, effect budgets, images used too often or multiplied, a title before the hook, real images without a caption |
| `music.py` | lays a music bed under a finished film (looped, faded, ducked by the voice) without re-rendering the picture |
| `check_clips.py` | the narration check: clips whose end was not said, was cut off, or was heard differently from the script (section 23) |
| `check_words.py` | photographs every word a board film writes on screen, so each spelling is read before the final mix |
| `long_film.py` | long films: resumable full-quality render, music mix with the voice kept in sync, final checks, a lighter copy |
| `youtube_upload.py`, `resumable_upload.py` | uploads the film to the user's channel as private, sets the thumbnail and the publishing date; `open` starts the upload before the render is done (sections 24, 28) |
| `youtube_search.py` | searches YouTube with the user's own Google project: what exists on a subject in a language, with views, length, date and subscribers (about 100 searches a day; an API key in the header `X-Goog-Api-Key` is enough) |
| `brushfont.py` | the user's lettering for the words on screen (Gingsul): install, proof sheet, repaired letters, macrons, digits (section 25) |
| `check_empty.py` | the no-empty-screens check: flags every stretch where a shot shows only its ground |
| `check_sync.py` | the no-early-words check: every on-screen word the narrator says appears when (or after) it is said |
| `pauses.py` | measures the real silence at every sentence end and inserts the missing silence (full stop 0.60 s, question 0.75 s, colon 0.40 s, run-on comma 0.22 s), voice untouched, word timing shifted |
| `press.py` | press material: a captured web article as a torn paper clipping, marker highlight on its spoken cue, typed quotes, and `sync(globals())` so labels never show a word before it is said |
| `capture_article.js` | Playwright capture of one article paragraph (or headline) with the boxes of the phrases to highlight, for `press.article()` |
| `remotion_export.py` | exports an act's grounds, fonts, logo, soundtrack, word timing and palette to a Remotion project (section 18); `templates/remotion/cues.ts` cues on spoken words in React |
| `shorts.py` | vertical Shorts cut from the finished film: hook headline, word-synced subtitles, call to the full video |
| `brand.py` | channel branding: the official SVG logo, watermark, reveal, signature, subscribe / like / comment / share / next-video CTAs, CTA placement from the narration's pauses, the YouTube end screen (config: `brand/brand.json`) |

## Phases

### 0. First, ask the user which style (every new video)

Before reading the transcripts in detail, before any storyboard, image search or prompt, ask the user which style this video should use, and wait for the answer. The user: « make sure when I start a new video I get to choose ». Never pick a style yourself, and never assume the last film's style, even when the narration arrives without a word about it. Skip the question only if the user names the style in the same request.

**How to ask:** send the picture menu `examples/style_menu.jpg` (SendUserFile, `display: render`), then one short message with the numbered list below and one line saying which one you would take for this subject and why. Use a normal message, not AskUserQuestion: it holds four options, and the user must see them all. The numbers are the ones on the picture.

1. **Charcoal and chalk**: black paper, one warm light that uncovers the scene as it is said. Legends, mysteries, wars, crime (sections 29 and 30: a whole film was made in it, *Les oni*, and the user called its first act « actually amazing »).
2. **Woodcut print**: light carved out of a black block, then one strong colour printed on the word. Bold, readable on a phone, almost any subject (section 29).
3. **Hand-coloured engraving**: black lines first, then faded colours soak in. History, science, exploration (section 29).
4. **Blue watercolour with living paintings**: ChatGPT paintings in one blue soak into the parchment, a word or a shadow changes inside the picture (sections 22–25, *Les Aïnous*, *Samouraïs*, *Les oni*). In December 2026 the user found it no longer captivating enough: offer it, do not push it.
5. **Infinite canvas**: one parchment board, a single pen draws ChatGPT ink sketches and handwritten words (section 19, *La traite atlantique*).
6. **Red storybook**: dark surrealist storybook illustrations in flat colour on a distressed red board (section 20).
7. **Paper collage**: real photographs and documents as torn prints, physical paper animations, editorial grounds and cuts (sections 6-12, *Histoire des armes*).
8. **Another style**: the user describes it or sends a reference image; match the reference (rule 13), and test it on one scene with their voice before the film.

A style the user adopts later joins this list, its picture goes in `examples/menu/`, and `python3 scripts/style_menu.py` redraws the menu.

Then, in the same question round, ask only what the chosen style needs:
- **Infinite canvas:** the drawing reference (their image, or `examples/sel_style_reference.png`), and whether they generate the drawings in ChatGPT.
- **Red storybook:** whether they generate the illustrations in ChatGPT from the master prompt (`examples/storybook_PROMPTS.md`), and which entrance animation (show `storybook_anim_test.py`'s reel first).
- **Paper collage:** real images first (Commons) or generated drawings, and a background reference if they have one.
- **Blue watercolour:** whether one accent colour is wanted and for whom (*Les oni*: one red, for one character), and the lettering font file (Gingsul is not in git: `scripts/brushfont.py install`, section 25).
- **Charcoal, woodcut, engraving:** whether one colour is kept for one person or thing in the whole film, and the lettering font file if words are wanted (`scripts/brushfont.py install`, section 25).
- **All:** music (theirs, or an original bed composed in code) and how much text they want on screen.

Write the answers into `episode.json` (`"style": "board" | "collage" | "storybook" | "aquarelle" | "charcoal" | "woodcut" | "engraving" | "custom"`, plus any reference path) and follow that style's sections for the whole film. If the user changes style mid-film, ask again before rebuilding.

### 1. Script → acts

- **Read every transcript.** The transcript is the source of truth: every visual must illustrate a line that is actually spoken. Don't invent facts, and don't put numbers on screen that the narration does not state (no ages, no dates, no headlines it doesn't say).
- **Group the clips into acts** of 40–90 s, each with a title.
- **Analyse the narration first:** `python SK/scripts/storyboard.py --all` (from the project folder) reads every sentence and proposes, for each:
  - **purpose:** what the sentence does: date, number, fraction, place, journey, person, people, quote, comparison, process, list, correction, document, reveal, detail, action, emotion, or plain idea;
  - **technique:** from the whole toolkit, with no repeat in a row and no special technique twice within three shots;
  - **weight:** complex, medium or simple, alternated so the film breathes; emotional lines are always simple;
  - **cue word and time,** and a **cut** into the shot.
  It also writes `timing/plan.md`. Read it as advice: fix what it misreads and keep what the user asked for.
- **Plan the hook first.** The first 10 seconds decide whether the viewer stays. Open on the film's strongest image, full frame, with the narration's first line; no chapter label, title card or logo before something has happened (the act 1 kicker waits until the second shot or is dropped). If the narration's opening line is weak, tell the user and suggest moving a stronger line or the closing question to the front as a cold open, before they record.
- **Plan one returning motif and the ending.** Pick one visual idea that comes back transformed (on *Histoire des armes*, the HUMAIN → DANGER distance line returned longer for gunpowder, then as DÉCISION → CONSÉQUENCES). Make the last image answer the first (the hand on the spear answers the spear in the mud). A film that closes its own loop feels authored.
- **Plan the shots.** For each act, write a shot list: transcript sentence → visual → which assets → which technique → the words that trigger each reveal. Some moments get complex motion graphics; many should stay simple (one image, a slow push, a few words).

### 2. Storyboard, visual identity, background theme, asset list

- **Show the storyboard first** on a Design canvas artifact: an overview board plus one board per act. Each shot shows its cue words, the on-screen text, the visual, and whether each asset is drawn in code or needed from the user.
- **Settle the episode's visual identity** (see "Visual identity" below). Put a one-line `"subject"` in `episode.json`. `storyboard.py` prints the identity the engine derived and why. Override it if needed (`"palette": "crime/historical"`), and show the user its page: `python SK/scripts/identity_board.py --page <identity> out/identity.png`.
- **Choose the episode's background theme.** History films use `astrolabe` by default (it is chosen automatically when `episode.json` names no theme). Otherwise pick one from the same identity family as the visual identity (`identities.THEME_IDENTITY`; a mismatched theme is replaced by the identity's paper) and the subject (see "Background themes" below), set it in `episode.json`, and show the user a still plus a 15 s preview (`python SK/scripts/bg_motion.py out/bg_preview.mp4 15`) before any act uses it.
- **Split the assets** into:
  - (a) things the code draws (see `references/prompts.md`, "Things code draws better");
  - (b) **real images**: objects, artefacts, sites, documents, paintings and archive photographs that exist (see phase 3);
  - (c) generated drawings, only for what no photograph can show (prehistoric scenes, reconstructions, a symbolic close-up);
  - (d) things only the user can give: photos of real people.
- **Real people come only from the user's own photographs**, used as torn prints. Never redraw or generate a likeness.

### 3. Images: real first, then prompts

**Use a real image whenever one exists.** The user prefers real photographs, museum objects, archive pictures and public-domain paintings to generated pictures. Generated drawings are only for what was never photographed.

1. **Search Wikimedia Commons.** Write `sources.json` (slot → 2–3 queries, in English and in the subject's language), then:
   `python SK/scripts/commons.py search sources.json out/commons`
   It keeps only public domain, CC0, CC BY and CC BY-SA files and draws one contact sheet per slot (`out/commons/<slot>.jpg`). It pauses between slots, honours `Retry-After` and resumes where it stopped, so run it in the background.
2. **Pick by looking at the sheets.** Choose what shows exactly what the sentence says (the real Schöningen spear, a sword found in the Thames), not something merely related. **A nearby subject is an unrelated image to the viewer:** on *Les très grands nombres* the user rejected a Persian miniature of chess at court (a different legend), a 1960 farm photo for « le premier sac est vide », a memorial plaque standing in for a portrait, a weathered milestone whose M could not be read and a peg toy that was not a Tower of Hanoi. When the image is not the thing itself, use a drawing (below) or nothing. Avoid photos of people unless the user agrees. Record picks in `picks.json` (`{"P02": "File:..."}`).
3. **Download:** `python SK/scripts/commons.py get P02 "File:..."` (saves `assets/P02.jpg` and its credit).
4. **When Commons rate-limits this machine** (HTTP 429 is common on shared cloud IPs), first try `python SK/scripts/commons.py fetch P02 "File:..."`: it needs no API call (it reads the URL and licence `search` stored) and, when the file server refuses, takes a resized copy from Commons' `Special:FilePath` thumbnail server at a standard width below the original (1920, 1280…), which usually still answers. On *Les très grands nombres* the API and file server returned 429 for hours while `fetch` downloaded every pick at once. Only if that fails too, give the user the links and let them download.
   `python SK/scripts/commons.py links` prints a table of every pick not yet in `assets/`: the code to save it as, the file page and the **direct file link** (the direct link opens the original image; a file page can show a different picture first). Put each link in a markdown link or a code block so it doesn't break across lines. When the user uploads the files, save them under their codes and record the credits with `python SK/scripts/commons.py credit P02 "File:..."`.
5. **Nothing free found?** Tell the user which slots have no public-domain or freely licensed image, and **ask them to search** (museum sites, Europeana, Gallica, the Met open access, their own photos) before falling back to a generated drawing.
6. **Credits are mandatory** for CC BY and CC BY-SA: `assets/credits.json` feeds a `CREDITS.txt` the user pastes into the video description. **No credits card in the video** unless the user asks for one (the user's choice on *Histoire des armes*). For images the user found and uploaded, ask for the file page link so the author and licence can be recorded.

Real images get the identity's treatment (sepia duotone in history) and are placed as torn prints, full-bleed plates or split screens like any other image.

**Generated drawings** (only for what remains, and for every legend, story or scene that was never photographed or painted: the wheat-and-chessboard legend has no historical picture, so the king and the sage, the empty sack and the sack of wheat were drawn):

- **Style reference from the film itself:** crop a public-domain engraving the film already uses (the 1884 *Popular Science Monthly* Tower of Hanoi) to one clean drawing and give it to the user as `style_reference.png`; once the first drawing is approved it replaces the reference. The drawings are printed with `cutout.ink_image(path, width)`, so they sit on the film's paper in its ink, on a light ground (`cream`, `paper`, `theme`): an ink drawing on a dark ground does not read. Caption each « Illustration ».
- **Check period details** in what comes back (modern Staunton chess pieces in ancient India were sent back as « replace the pieces with carved elephants, horses, chariots, foot soldiers »), and **lettering** (the Roman M and « MDCCLXV » were checked letter by letter).
- **Prompts go in the project's `PROMPTS.md`** with codes (`G01`, `G02`…); the act loads the drawing when `assets/G01.png` exists and a labelled placeholder until then, so uploading is all it takes.

- **Ask which tool and which style.** Ask which image tool the user generates with (ChatGPT, Midjourney, others) and whether they have reference images.
- **Reference image plus a short prompt** (see `references/prompts.md`, "Reference-image workflow"). Crop the reference for the user to the single cleanest figure, with no UI, cards or icons.
  - Name only the 4–5 visual traits that matter, and the things in the reference to ignore.
  - Long style descriptions made the results look *nothing* like the references.
- **Give every prompt complete and ready to copy**, one code block per asset, numbered (`P01` plates, `C01` cut-outs). Do the first one alone; once approved, it becomes the style reference for the rest.
- **Every scene picture is made for the full screen, in every style.** The user: « make sure in the future we generate a full screen images ». Each scene prompt opens with « Wide landscape illustration, 16:9, the scene fills the whole frame from edge to edge, with no border, no margin, no vignette and no empty paper around it » and ends with « Keep every head, hand and key object well inside the picture, with a clear band of plain background, one tenth of the height, along the top and the bottom. » This replaces any older prompt block that asks for 3:2, soft edges or paper showing around the scene, the blue watercolour included. Only things that are not scenes (a cut-out, a pen drawing for the board, a single object) keep their plain ground.
- **Check every scene picture when it arrives:** `python3 scripts/check_screen.py OUT.jpg assets/.../G*.png` shows what the 16:9 crop loses and lists the ones to ask for again. Look at the sheet before writing the act. To repair one, give the user this prompt with the picture attached: « Use the attached image as the exact reference. Keep the same scene, characters, style and colours. Make it a wide 16:9 picture that fills the whole frame: continue the scenery to the left and right, and leave a little more background above the heads and below the feet. »
- **Cut-outs** say "Fill every surface with flat colour, nothing left paper-white. Plain empty ivory background", so the cut survives.
- **Fix with short follow-ups**, one change per message. **Never anime.**
- **Check each image as it arrives** and say what it will carry. One plate can serve two beats (the collapsing star also became the start of the black-hole `flip`).
- **Don't wait for every asset.** Build the act and use a code-drawn stand-in in the background's flat-shape style, loaded only while the file is missing, so the real asset swaps in by itself:
  `P.load(asset('c01_planet.png')) if os.path.exists(asset('c01_planet.png')) else stand_in()`.
  Never stand in for a person, an animal or a landscape.

### 4. Cut-outs: check every asset before use

Ask what each image is before cutting it:

- **Has its own painted background** (scenes, plates): use it as a print as-is. Don't cut it out, and don't add a background behind it.
- **A figure on plain ivory**: cut it out.

```
python SK/scripts/cutout.py sheet.png assets/hero_standing.png [--crop x0,y0,x1,y1] --mode standard
python SK/scripts/check_cutout.py out/check.png assets/hero_standing.png ...
```

| Mode | When to use it |
|---|---|
| `standard` | dark or saturated costumes. If eyes, teeth or lamp glass get holed, raise `--head` (0.2–0.35). |
| `gentle` | gold, cream or pale costumes close to the paper colour. |
| `edge` | near-paper skin, faces in close-up, pale animals. Fills holes so nothing shows through. |
| `ink` | pen-and-ink or engraved line art on white: the paper becomes transparent and the lines take the identity's ink, so the drawing reads as printed on the film's paper. Add `--backed` to fill the silhouette with light paper when the object overlaps other things. |

**Open the preview and look at it**, on magenta and on dark. Re-cut until both are clean. Only clean files go into `assets/`. This check is not optional.

**Ink drawings and engravings** (the user's ChatGPT ink plates, public-domain engravings): `cutout.py --mode ink`, or in code `cutout.ink_image(asset('P03.png'), 1800)`, which returns the drawing as RGBA with transparent paper and the identity's ink, ready for `mask_reveal`, `slide`, `drop`. A full-frame ink plate printed this way sits on the film's paper like an engraving; use `S.fullbleed` with the original file when the camera must move into it.

**Already transparent?** ChatGPT often returns RGBA PNGs with the background already removed (they look black or glowing in chat previews). Check the alpha first (`Image.open(f).mode == 'RGBA'` and transparent corners); if so, skip `cutout.py` but still run `check_cutout.py` and look at it. Pale highlights inside a figure can raise the flag count without being leftovers.

### 5. Acts, with their word timing

Build the acts one at a time. Word timing is created **together with each act**, not as a separate step:

- When `actN.py` runs `cue = make_cue(CLIPS)`, any clip without timing is aligned on the spot (faster-whisper `small.en`, locally, prompted with the clip's `.txt`) and saved to `timing/words.json` and `timing/words.txt`.
- **Order for each act:** write `CLIPS`; run the act once (the contact-sheet command creates the timing); open `timing/words.txt` (`word@seconds`) to pick cue phrases; write the scenes.
- **Re-align a clip** whose audio or transcript changed: `python SK/scripts/align.py 7`.
- **Never edit the user's audio** (*Les Anunnaki*: « Don't edit the audio anymore (Don't use your pauses.) »). Use the clips exactly as supplied: no inserted silence, no trimming, no re-timing of the voice. If a pause seems too short, tell the user which sentence and let them re-record; `pauses.py` runs only in report mode, and `--apply` only when the user asks for it in so many words.
- **(Report only, unless asked) the narration's pauses.** Synthetic voices run sentences together (0.0–0.3 s at full stops on *L'histoire de GTA*, which the user heard as « no silences when it needs to be »). Run `python SK/scripts/pauses.py` (a report of every sentence end and its real pause), then `--apply`: silence is inserted only inside existing gaps, the voice is never cut, `words.json` shifts with it, and `audio/_before_pauses/` keeps the originals. Numbers written in digits are flagged, not cut: place them by hand with `--at CLIP:SECONDS:PAUSE` after looking at the waveform. A comma whose words are joined is skipped. Run it again after replacing a clip.
- **Silence between clips and between acts:** pad every clip that ends a paragraph inside an act with about 0.45 s (total pause ≈ 0.8 s), and end every act on a hold, `END = cue.total + 1.2` (about 1.2–1.5 s of silence before the next act; a closing question holds 2.5 s). Without it the next act starts 0.3 s after the last word.
- **Check every clip is complete.** Whisper can skip speech that matches its transcript prompt word for word (clip 13 of the Hawking film came back with 19 of 61 words). `align.py` now retries automatically when it gets under 80 % of the transcript, but compare word counts after aligning anyway:
  `python -c "import json;t=json.load(open('timing/words.json'));[print(k,len(v),len(open(f'audio/{k}.txt').read().split())) for k,v in sorted(t.items(),key=lambda x:int(x[0]))]"`
- **Narration not in English:** set `VOX_LANG` on *every* command that aligns or loads an act, renders and checks included (without it a French clip is aligned as English and every cue breaks; on *L'histoire de GTA* three clips had to be re-aligned) (`VOX_LANG=fr python SK/scripts/align.py`; the multilingual `small` model is used, and a prompted pass that does not match the transcript is retried unprompted). `storyboard.py` and the topic analysis read English keywords, so write the `episode.json` subject in English and plan the shots by hand. Whisper splits elisions: *n'est* comes back as `n` + `'est`, *d'une* as `d` + `'une`, so cue the word before or after (`cue(1, 'Ce')`, `cue(1, "'archeologue")`); *l'hoplologie* written with ’ stays one token. Accents are folded for matching (`'sediment'` finds *sédiment*). Proper names can be misheard ("Thieme" came back as "Art Mutiem"): cue a neighbouring word instead.
- **Check every spoken number against the transcript before putting it on screen.** Synthetic voices read numbers wrongly: a take said « sept billions six cent… » for 7 625 597 484 987 (a digit group lost), another read « 1256 » so Whisper heard « 1156 ». Transcribe the clip with the `medium` model (`faster_whisper.WhisperModel('medium')`, audio decoded with ffmpeg) and compare; if the voice is wrong, ask for a re-recorded clip with the number written out in words, and keep it off screen until then.
- **Whisper can invent words** at the start of a clip (« La première, à la fin de l'année 7… » at 0 s before the real first word): drop them from `timing/words.json` and rewrite `words.txt` with `align.save_timing`.
- **Cue pitfalls:** `cue()` finds the *first* occurrence, so a repeated word needs its number (`cue(11, 'one', 2)` when "no one" comes before "one-way"). Hyphenated words split into separate tokens (`one`, `-way`). Punctuation is ignored, so `'Pole.'` and `'Pole'` match the same word.

Copy `templates/act_template.py` to `actN.py`. Rules:

- **Scenes** are `sX(t, D)` returning a `Shot`. Every reveal uses `w(cue(clip, 'phrase'))`; cuts are `cue(...) - LEAD` in `SHOTS`; `END = cue.total` (last act: `+ 3.0` to hold the end title).
- **Layers — put each thing on the right one:**
  - `s.mid`: the paper on the desk (prints, documents, clippings, cut-outs) **and the marks made on it** (marker circles, stamps). Marks on `s.top` drift off their words when the camera zooms.
  - `s.top`: headline type that is part of the composition.
  - `s.hud`: captions, red labels, the chapter kicker. Fixed to the screen, so camera zooms never push them off-frame.
- **Camera — at most one purposeful move per shot, and about one shot in four with none** (locked off; see Craft 2):
  - `s.camera(z0, z1, focus0, focus1)`: slow drift across the shot (1.00 → 1.03–1.08).
  - `s.push(at, dz, focus)`: push in when something becomes relevant; the focus stays put.
  - `s.zoom_to(rect, at, dur, fill, back_at=)`: travel from the full composition into one image.
- **Cuts:** the third item of a `SHOTS` entry picks the transition: `'lr'`/`'rl'` torn wipe, `'up'` new sheet laid over. Vary them. Elements already present when a shot opens start at `ENTER`, so the wipe reveals the new composition landing.
- **Typography:** `words(layer, xy, text, size, t, [one cue per word])` (give one cue per *token*, separators like `·` included, or the last word never appears) (each word rises as it is spoken), `tag(...)` for a red label, `underline(...)`, `kicker(s.hud, t, n, 'Act title')` on the first shot of each act (in act 1, on the second shot: nothing comes before the hook). Big type: 2–4 words. Typed captions (`font=F_TYPE`) are short quotes from the narration.
- **Text budget:** one text element per shot, two at most, and some shots with none (Craft 1). A list the narrator reads is shown by images, not by three labels.
- **Layout:** one idea per shot; keep decoration-free space in the centre; nothing over the corner shapes that matters (red on terracotta is unreadable).
- **Violence is implied only.**

### 6. Physical scrapbook presets

All in `presets.py`; every one is configurable (position, start, duration, rotation) and takes any RGBA item: `print_card(photo)`, transparent cut-out PNGs, `load('x.svg')`, `text_item('WORD', size)`, `paper_card(...)`, `clipping(...)`, `document(...)`.

| # | Preset | Use it when the narration… |
|---|---|---|
| 1 | `page_flip` | turns to a new chapter, a book is opened, "least finished" |
| 2 | `drop` | introduces a photograph or person |
| 3 | `unfold` | reads out a record, letter, diagnosis, chart |
| 4 | `clipping` + `slide` | mentions publication, the press, a public event |
| 5 | `tear_reveal` | reveals who or what something is ("The man is…") |
| 6 | `stack` | lists people, years, editions, evidence |
| 7 | `stamp_hit` | gives a verdict, a date, a refusal (pass `shot=s` for the kick); three per film at most |
| 8 | `mask_reveal` | opens an act or a memory: the image appears through a torn hole |
| 9 | `slide` | moves a document into the story ("Back in England sits…") |
| 10 | `assemble` | something comes together or breaks apart (`reverse=True`) |
| 11 | `flip` | a before/after: young → old, theory → result |
| 12 | `Shot.zoom_to` | the camera should single out one image from the composition |

**Do not animate everything at once.** One physical action per beat, chosen by what the narration is doing; the rest of the frame stays still or drifts. Mix durations (0.8–1.6 s) so nothing feels repetitive.

### 7. Editorial annotations

`annotate.py` makes the film feel like an editor marking up text, photographs and documents in real time. Every mark is drawn by a pen: anti-aliased strokes with pressure taper, a seeded hand tremor (identical on re-render), quick-start/soft-finish easing, and a small overshoot (rings loop past their start, corners overshoot, emphasis swells and settles). Each one makes its own sound (marker scratch, swipe, tick, air swell).

| Family | Function | Use it when the narration… |
|---|---|---|
| Text | `sweep(layer, box, t, start)` | names the key word or phrase (draw it **before** the text) |
| | `underline(..., double=True)` | stresses a word or a figure |
| | `ring(layer, box, ...)` | singles out one word or one detail |
| | `outline(layer, box, ...)` | quotes a phrase or a line on a document |
| | `strike(layer, box, ..., scribble=)` | corrects or rejects something ("Short" → "Brief") |
| | `emphasis(layer, xy, word, size, t, start)` | a word turns to the accent colour and swells, then settles (draw the word with this, not `words()`) |
| Photos | `ring` / `arrow(layer, p0, p1, ...)` | points at a person or an object in the picture |
| | `frame` / `corners` | isolates an area of a photograph |
| | `spotlight(layer, centre, r, ...)` | the eye must go to one place; draw it **last** on `shot.mid` |
| | `magnify(layer, layer.copy(), centre, r, zoom, to, ...)` | a small detail must be seen up close (a loupe with a leader line) |
| | `focus(shot, box, at, hold)` | the camera travels into the detail, holds, and pulls back |
| Documents | `mark(layer, xy, 'tick' / 'cross' / 'star' / 'dash' / 'question', ...)` | margin notes on a record |
| | `bracket(layer, x, y0, y1, ..., side=)` | groups lines that belong together |
| | `stat(layer, xy, '237 WEEKS', size, ...)` | a number the narration says: soft sweep + accent swell |
| | `connect(layer, [points], ..., dashed=, arrowhead=)` | links two items, or a document to a note |
| | `presets.stamp_hit(...)` | a verdict or a date lands with impact |
| | `bars(layer, box, values, ..., highlight=, fill_at=)` / `wedge(layer, c, r, a0, a1, ...)` | a chart where only the named part fills with the accent |

**Placing them:**
- **Boxes for text:** `words_box(xy, line, size, 'word')` gives the box of one word inside a `style.words()` line, and `text_box(...)` the whole line. Never guess pixel boxes for type.
- **Layers:** marks on paper and photos go on `shot.mid`, marks on headline type on `shot.top`, marks on captions on `shot.hud`, so they stay glued to what they mark during camera moves.
- **Lifetimes:** pass `until=<cue>` so a mark leaves when the narration moves on: `exit='settle'` (fades to a 35 % trace), `exit='fade'` (lifts away), or omit for marks that must stay (strikes, stamps).

**Style rules:**
- **One mark at a time,** on the word that names the thing. A frame holds at most two or three active marks, and earlier marks settle.
- **Colour** (from the episode palette): the accent for the mark the narration is on, the soft colour for background sweeps behind figures, secondary ink for spotlights and chart axes, and accent2 only as a second colour. In the editorial palette these are terracotta, beige, charcoal and muted orange.
- **No glows, neon or particles.** Strokes are 5–9 px; the spotlight dims to about 40 %.
- **Only highlight what is spoken.** Never circle a detail, box a phrase or fill a chart section the narration doesn't mention.

### 8. Storytelling toolkit

All of these plug into the same `Shot`, layers, camera, sounds and paper style. Pick by what the sentence does (see the planner above), not to show off.

**Transitions** (`transitions.py`), named as the third item of a `SHOTS` entry:

| Cut | Use it for |
|---|---|
| `'lr'`, `'rl'`, `'up'` | ordinary cuts (torn wipes and a new sheet laid over); the default |
| `'pageturn'` | a new chapter or a turn in the story |
| `('circle', {'at': (x, y)})` | opening from a point: a place, a detail, a reveal |
| `'shape'` | a change of subject or side (comparisons, corrections) |
| `('zoom', {'at': (x, y)})` | diving from the old shot into a detail that becomes the new shot |
| `'collage'` | montage, lists, several people or events |

Never use the same special cut twice in a row; most cuts in a film should still be the plain torn wipes.

**Maps** (`maps.py`): `WorldMap(box)` draws a printed map with beige land, ink coastlines and a faint graticule, with the paper itself as the sea.
- `zoom(t, [(t0, view), ...])` gives camera-like zooms (log-interpolated); `around('Italy' | (lon, lat), km)` frames a place.
- `draw(..., highlight={'GBR': cue})` fills a named country on its cue; `border()` draws a country's outline in marker, then fills it.
- `route([...stops])` draws a dashed journey with a travelling dot; `marker(lonlat, 'LABEL')` drops a pin with a paper label.
- `city('Geneva')` looks up the 243 bundled cities; `map_card()` makes a printed map as a paper object, to unfold, drop or slide.
- Held views are cached (about 16 ms), and a zooming frame costs about 0.6 s.

**Timelines** (`timeline.py`): `Timeline(y0, y1, box, step)`.
- `axis()` draws the rule, ticks and years.
- `event(year, label, start, side, until=)` makes a card pop on the spoken date; `era()` brackets a span; `now()` slides a marker along the dates.
- `focus(shot, year, at)` moves the camera along to a date; `year_counter()` rolls the year digits.

**Charts** (`charts.py`, alongside `annotate.bars/wedge/stat`):
- `line_chart(... mark=(x, 'LABEL'))`, `compare([(label, value)...])`, `unit_grid(total, k)`;
- `counter(a, b)`, `flow([(xy, 'LABEL')...], starts)`, `scale([(label, value)...])` (circle area follows the value).
- Only chart numbers the narration states.

**Objects** (`objects.py`):
- `newspaper(headline, date, photo=)`, with an invented masthead, never a real paper's name;
- `letter(lines)`, `polaroid(img, caption)`, `sticky_note(text)`;
- animated: `envelope(layer, letter, ...)`, where the flap opens and the letter rises; `spin_in(...)`, the newsreel front page, at most once a film; `tape()`; `pushpin()`;
- every builder returns RGBA, so all presets apply (drop, slide, unfold, flip, stack).

**Camera** (`style.Shot`), on top of `camera`, `push`, `zoom_to`:
- `pan(at, dx, dy, dur)`: a lateral dolly across the desk;
- `drift(amp)`: subtle handheld float for quiet shots;
- `rack(at, sharp='mid', amount, before='top')`: a focus shift between depths;
- `layer(depth)`: extra planes at any parallax depth (0.6 for a far cut-out, 1.4 for a near foreground prop) to build layered compositions where elements overlap and cast shadows on each other.

**Sounds** for all of it are registered automatically: `pin`, `pencil`, `whoosh`, `envelope`, `tape` and `pop`, plus the earlier ones.

**Real images before drawings:** a diagram earns its place only when it explains what no image can (rule 27). For an object, a place or an action, use the real image or a camera move into a plate.

**Pacing rules:**
- Alternate complex beats (a map zoom with a route, a flow diagram, a collage) with simple ones (one image, slow push, a few typed words).
- Emotional lines are always simple.
- Do not reuse one technique within three shots unless the story repeats on purpose.

### 9. Editorial typography

`typo.py` is the type system. Typography carries the explanation at the moments that need it, and stays out of the way otherwise.

**Hierarchy**: `Text(s, role)`. Each role has its own English face and Arabic face, size, colour, case and tracking:

| Role | English | Arabic | For |
|---|---|---|---|
| `headline` | Archivo Black 128, caps | Noto Kufi Arabic 900 | discoveries, the idea of an act |
| `subhead` | Archivo Black 64, caps | Noto Kufi 800 | secondary lines, contradictions |
| `statement` | Fraunces 700, 76 | Noto Kufi 700 | dramatic or emotional lines, word by word |
| `name` | Playfair 700, 92 | Amiri Bold | people (with `name_card`) |
| `date` | Archivo Black 300, accent | Noto Kufi 900 | years (with `big_number`) |
| `stat` | Archivo Black 240 | Noto Kufi 900 | numbers the narration states |
| `caption` | Special Elite 42 | Noto Naskh 500 | explanatory captions (typed) |
| `quote` | Fraunces 500 italic, 64 | Amiri | quotations |
| `label` | Inter 600, 26, caps, +6 tracking | Noto Naskh 600 | places, kickers, small labels |
| `term` | Archivo Black 56, caps | Noto Kufi 800 | technical terms (with `term_card`) |

Colours come from the episode palette: ink, secondary ink, light ink and accent (warm black, charcoal, cream and terracotta in `editorial`). Override any of size, colour, tracking, `max_w`, alignment and line height per `Text`.

**Animations**: `T.draw(layer, xy, t, start, anim=..., cues=[one per word], accent={'WORD': at}, until=, anchor=)`:
- `words`: each word rises inside its own slot (clipping mask).
- `letters`: letter-by-letter stagger.
- `lines`: line reveal from behind a mask.
- `scale`: words scale into position with a slight overshoot.
- `slide`: words arrive from alternating directions.
- `assemble`: scattered letters converge into the line.
- `split`: each line slices through its middle and the halves pull apart, then rejoin; use it for contradictions.
- `tracking`: letter spacing closes from wide.
- `cutout`: each word on a paper scrap, dropped onto the desk.
- `mask` with `shape='circle' | 'diagonal' | 'bars' | 'rect'`: revealed through a geometric shape, with a trace in the accent colour.
- `stamp`: rubber-stamp impact (pass `shot=s` for the camera kick).
- `type`: typewriter.
- `accent`: any word turns from its ink to the accent on its cue (`accent_colour=S.accent(s)` on dark grounds; `type_page` does this itself).
- Marker work: `T.box('WORD', xy)` gives the exact box for `annotate.sweep / underline / ring / strike`.

**Compositions:**
- `press(...)`: newspaper headline; the rules draw, the dateline types, the headline wipes in behind a rule in the accent colour.
- `big_number(...)`: oversized numerals whose digits roll into place, with a label and an accent bar.
- `term_card(...)`: the term, a typed one-line gloss and a bracket.
- `name_card(...)`: a small-caps role line, the name in display serif, and a short rule.

**Arabic:**
- Text containing Arabic is shaped with HarfBuzz (Pillow + raqm) and laid out right to left, aligned right by default.
- Letter-level animations fall back to word level, because Arabic letters join.
- The typewriter re-shapes each frame, so letters connect as they are typed.
- `big_number(..., lang='ar')` and `Text(..., digits='arabic')` give Arabic-Indic digits (١٩٨٨).
- Arabic needs looser line height (1.5) for its dots and marks; this is automatic except for numerals.
- Fonts are bundled under the SIL Open Font License (`assets/fonts/OFL-arabic-fonts.txt`).
- Check every Arabic line with a native reader; never machine-guess wording.

**When to use type** (`storyboard.py` adds a *typography* column; about 40% of sentences at most, labels and tags included, and at least a quarter of the shots with no text at all):

| Narration | Typography |
|---|---|
| a discovery | `headline` with `scale` or `lines` |
| a historical date | `big_number` (role `date`) |
| a number that matters | `big_number` (role `stat`) or `annotate.stat` |
| a name, at its first mention | `name_card` |
| a contradiction | `split`, or `annotate.strike` + `accent` for a correction |
| a short dramatic or emotional line | `statement` word by word, nothing else on screen |
| technical terminology | `term_card` with a one-line gloss taken from the narration |
| a quotation | `quote` with a `mask` reveal |

**Rules:**
- Never two big type moments in a row, and never the same animation within three moments.
- Most sentences stay with images.
- Type sits in generous negative space, often asymmetric: a headline on the left third with a print on the right.
- Type must stay readable at 1920×1080: captions at least 40 px, labels at least 24 px, accent-coloured text large.

### 10. Scene environments and compositions

**Every shot is its own editorial page.** The episode background (`themes.py`) is one environment among ten, not a wallpaper behind everything. Change the ground *and* the arrangement: scale, position, layering and the elements' relationship with the frame.

```
S.env(s, 'charcoal')          # inside a scene; style.compose draws this ground instead of the theme
colour = S.ink(s)             # light ink on dark grounds, dark ink on light ones (from the palette)
hi = S.accent(s)              # the highlight that reads on this ground and suits the scene's mood
```

| Environment | Ground | Use it for | Composition that fits |
|---|---|---|---|
| `theme` | the episode's animated background | continuity; the most common ground (≤ 40 %) | collage of prints, documents and type |
| `paper` | warm paper, no shapes | calm explanation, documents | prints and documents |
| `cream` | minimal light ground, one hairline rule | one idea, one quote, generous space | `type_page`, or one print on the thirds |
| `charcoal` | the palette's dark ground, with grain | drama, death, turning points, night | `type_page` in light ink, or one lit print |
| `accent` | solid ground in the palette's colour (`terra` still works) | one statement or one number, rarely | `type_page`, `big_number` in light ink |
| `halftone` | manga halftone + speed lines | action, manga and comics subjects | `panel_grid`, cut-out action |
| `archive` | aged newsprint with faint columns, smooth | history, dates, the press, records | clippings, documents, stacks |
| `geometric` | big flat shapes, diagonal split | comparisons, systems, two sides | `split`, two cards facing |
| `grid` | clean graph grid | infographics, charts, timelines | `charts.py`, `timeline.py` |
| `bleed` | none | a photo or illustration that speaks alone | `fullbleed`, `letterbox`, `split` |

**Compositions** (`scenes.py`):
- `fullbleed(s, img, t, start, ken, focus, focus_to, darken)`: the image fills the frame with a slow Ken Burns move; `darken` shades the bottom so captions read.
- `split(s, left, right, t, start, ratio, divide='tear'|'line'|'shape')`: two images face each other.
- `type_page(s, text, t, start, role, …)`: one sentence owns the frame.
- `panel_grid(s, images, t, starts, cols)`: a manga page or contact sheet, panels landing on their cues.
- `letterbox(s, img, t, start)`: cinematic bars close in for a dramatic beat.
- `rule_of_thirds('left'|'right')`: anchor points for asymmetric layouts.

**Every ground is smooth.** All environments (paper, cream, archive, grid, geometric, charcoal, accent) and the background themes take only a faint cloud and a fine paper grain, never large mottling, foxing blotches or tide-mark stains: on screen they read as dents and dirty patches (the user's note on *Histoire des armes*, first on the dark and red pages, then on every colour). The identity's `mottle` setting no longer adds blotches. Vignettes are even darkenings toward the edges.

**Planning:** `storyboard.py` now adds an **environment** column. It picks from each sentence's purpose, never repeats either of the two previous environments, keeps each within its share (`scenes.CAPS`), and gives dark or solid grounds only to short, strong beats. On the Berserk narration it used all ten environments across 54 sentences with no back-to-back repeat.

**Rules:**
- Never force a background behind every shot. A full-screen illustration, a split screen or plain charcoal type is often stronger.
- No two consecutive shots share an environment *or* a layout. Alternate collage, full-bleed, type and diagram.
- **Dramatic** moments: `charcoal`, `bleed`, `letterbox`. **Historical** information: `archive`. **Explanations**: `cream`, `grid`, `paper`. **Complex subjects**: rich collages on `theme` or `archive`.
- Join different environments with the strongest cuts: `pageturn` into archive, `circle` or `zoom` into a full-bleed image, `shape` between the two sides of a comparison, torn wipes for the rest.
- Brand constants hold everywhere: the same typefaces and roles, the episode palette, paper grain on every ground, torn-edge prints and pen-drawn marks. Every ground is built from the palette, so a manga episode's archive page is off-white and ink, a space episode's is pale blue. Text on dark grounds uses `S.ink(s)`, highlights use `S.accent(s)`.

### 11. Visual identity: art-directed per video, toned per scene

**The engine builds a visual identity for every video from its topic.** Ten categories are starting points, not limits. Each one is a full identity: colour roles with HEX values, chart series, paper texture, image treatment, a type pairing, and the scene environments it favours. The topic decides the final identity.

**Files:**
- `scripts/identities.py`: the design tokens. There's one editable block per identity, plus regions and periods. No other module hardcodes a colour.
- `scripts/palette.py`: the engine. It analyses the topic, builds and repairs the identity, and provides moods and image treatment.
- `scripts/identity_board.py`: the reference guide.

```
episode.json   {"subject": "Berserk: Kentaro Miura and Kouji Mori"}           # "palette" defaults to "auto"
               {"palette": "manga_ink/dark"}                                     # force an identity / variant
               {"palette": {"base": "manga_ink", "accent_primary": "#C4842A"}}  # the video's own colour
python SK/scripts/palette.py "the history of Japan from the Meiji restoration"   # what the engine derives, and why
python SK/scripts/identity_board.py --all out/identity                           # the guide: pages, overview, topic board
```

| Identity | Character | Grounds | Accents | Texture · images · type |
|---|---|---|---|---|
| `editorial` | Vox explainer | warm off-white #F3ECDF, ink #1E1C1A | terracotta #CD5830, teal #1F6F74, yellow marker #F2C14E | fibre paper · natural · Archivo Black + Fraunces |
| `history_archive` | document from a drawer | parchment #E6D5B0, walnut #2A1D13 | oxblood #7E2219, brass #7A5C22, gold wash | smooth parchment, fine specks · sepia duotone · Playfair + Special Elite |
| `science_space` | deep space | chalk blue #E4E9F2, space navy #0A0F24 | violet #5B3FD0, cosmic blue, amber starlight #FFB547 | star field · cool · Archivo + Inter |
| `manga_ink` | manuscript page | white #F6F4EE, pure black #0B0B0B | vermilion hanko #C42A1A, screentone grey | screentone · ink (B/W) · Archivo Black |
| `crime` | case file | cold grey #DADDDF, manila #D9C59A, #101418 | dried crimson #8C1C1C, steel blue, tape yellow #F2C230 | photocopy toner · cold duotone · typewriter captions |
| `technology` | interface | cool white #EDF0F3, graphite #0A0E14 | electric blue #1F5BE0, teal, cyan #2FE0FF, lime #B8F03A | dot grid · cool · Inter throughout |
| `philosophy` | marble and lapis | ivory #F1ECE2, aubergine night #1A1730 | lapis #2B4A9B, gold leaf #E3C278 | marble veins · warm · Playfair + PT Serif |
| `nature` | field notebook | linen #EEEBDD, forest #12201A | forest #2F6B3F, clay #A0552A, leaf #C9E27A | deckle fibre · natural · Fraunces |
| `culture` | museum | warm stone #EFE6DA, #22151C | plum #7A2A4E, turquoise #1F7A78, saffron #F0B44C | canvas weave · warm · Playfair + Fraunces |
| `economics` | the financial page | salmon #F6E7D9, navy #0F1A2B | market blue #0F4C81, gain green #1E7A4C, loss red | ledger rules · natural · Fraunces + Inter |

**Colour roles** (the same 17 in every identity): primary / secondary / minimal / dark / solid grounds; primary / secondary / muted / on-dark text; primary / secondary / on-dark accents; highlight (marker sweeps, tape, washes); border; divider; soft fill; texture tint. There are also five ordered **chart series** (`charts.series(i)`). Modules read them as `palette.ACTIVE.paper`, `.accent`, `.highlight`, `.chart` and so on.

**How the topic shapes the identity** (`palette.analyse` reads the transcript and episode.json `subject`, with the subject weighted 5×):
- **Category:** keyword scores pick the base. Unknown subjects fall back to `editorial`.
- **Variant:** a sub-genre within the category.
  - `manga_ink/dark` (seinen, horror, revenge; titles like Berserk or Attack on Titan) vs `manga_ink/bright` (adventure, shonen; One Piece).
  - `science_space/cosmos` vs `/lab`.
  - `technology/retro` (history of computing: beige plastic, phosphor green) vs AI.
  - `nature/ocean` and `/arid`.
  - `economics/crisis`.
  - `crime/historical`.
- **Second subject:** its accent becomes the supporting colour.
  - "The history of X" puts X's identity on archive paper, with sepia prints and an archive opening.
  - "The history of computers" leads with `technology/retro`, not history.
- **Region:** shifts supporting colours towards the place's visual culture. Japan: beni red and ai indigo. Maghreb: zellige green, Majorelle blue, saffron. Also Islamic world, China, Egypt, the classical world, India, Russia and others. For history, culture, editorial and philosophy it also sets the accent.
- **Period:** changes the atmosphere. Antiquity: stone and bronze. Medieval: lapis and gold. World wars: khaki, olive, gunmetal, drained colour. Cold war: concrete. Contemporary: cleaner paper.
- **Tone:** dark or bright, from the narration's emotional words. It shifts the balance of dark and light compositions.
- **Contrast is repaired automatically, never the grounds:** body text 7:1, secondary 4.5:1, accents 3:1, light text 4.5:1 on the solid ground, ink 4.5:1 over the highlight. Every change is listed in `IDENTITY.why`.

**What the identity controls** (one identity, every element):
- **Grounds:** all ten environments are built from its colours and texture overlay (`scenes.py`).
- **Type:** its fonts replace the role defaults (`typo.py`).
- **Highlights:** marker sweeps use the highlight colour (`annotate.py`).
- **Charts:** series colours (`charts.py`).
- **Images:** prints, full-bleed images, splits and panel grids get its treatment (`palette.treat`). Sepia and cold are duotones built from the identity's own dark and light grounds, so photographs belong to the film.
- **Maps:** land, coast and border colours (`maps.py`).
- **Objects and transitions:** paper colours and rules.
- **Background theme:** the `theme` environment draws the episode's theme only when the theme belongs to the same identity family. Otherwise it falls back to the identity's own paper, so terracotta shapes never sit behind a technology film.

**A red accent means different things:** oxblood sealing wax in history, dried crimson on a cold case file, a vermilion hanko on a manga page, loss on the financial page. Choose the identity for what the colour should *mean*.

**Narrative colour** (variation without randomness):
- **Opening:** the film opens on the identity's signature environment: archive for history, deep-space dark for science, halftone for manga, case-file dark for crime, grid for technology and economics, full-bleed image for nature and culture, cream for philosophy.
- **Within the film:** each identity weights the environments it favours (`IDENTITY.bias`). Moods tone scenes inside the identity (table below). A dramatic turn moves to the dark ground, a key statistic to the solid ground.
- **Close:** a reflective close returns to cream or paper.
- **Planning:** `storyboard.py` prints the identity with its reasons, the mood arc and the environment plan.

| Mood | Grade | Leans on |
|---|---|---|
| `neutral` | none | accent |
| `calm` | slightly softer, warmer | accent2 |
| `wonder` | a little richer and cooler | accent |
| `hope` | warmer, lifted | accent2 |
| `triumph` | richer, warmer, more contrast | accent |
| `tense` | cooler, less saturated, more contrast | accent |
| `mystery` | cool, desaturated, a little darker | accent2 |
| `menace` | desaturated, hard contrast, darker | accent |
| `grief` | strongly desaturated, quiet | muted |

Moods are smoothed: grief and menace hold for two lines and aren't broken by a passing "but". A lone weak cue is ignored.

**Rules:**
- **Settle the identity before the storyboard.** Run `palette.py` on the transcript, read `why`, and override it if the engine misread the subject. Show the user its page from `identity_board.py`.
- **Accents mark what the narration is on.** Never put an accent on more than one or two things per frame.
- **Tone changes only where the story does.** Hold a tone across its beat and never change colour shot to shot. Variety comes from environments and layouts; the identity gives continuity.
- **A new identity** goes in `identities.py` with all 17 roles, five chart colours, texture, image treatment, type, scenes and keywords. Check it with `python SK/scripts/palette.py --check` and look at its page before using it.
- **Never force cream, terracotta or any recurring palette** on a subject it doesn't suit.

### 12. Background themes

**History films use `astrolabe`** (from the user's parchment reference): smooth aged parchment with an even dark vignette, a large engraved astrolabe dial rising from the bottom edge and turning very slowly, two smaller dials drifting in the top corners, faint Latin lettering. The engraving stays faint so the collage always reads. It is the default for the `history_archive` identity (`identities.DEFAULT_THEME`); approved on *Histoire des armes*.

When the user gives a reference image for a background, match it (that wins over the rule below). Otherwise every episode gets its own background, but every theme speaks the design language of the user's original editorial background: the same paper, flat textured terracotta + beige corner shapes, translucent diagonal bands, thin dark lines and arcs, breathing dot grids, an open centre. Only the shapes and their arrangement change with the subject. Do not invent a new visual style (dark grounds, heavy patterns) unless the user asks.

| Theme | Subject | Its own shapes |
|---|---|---|
| `editorial` | default | the original reference: circles, bands, blocks |
| `cosmic_atlas` | science + space + biography | sun with orbit arcs and a travelling moon, light-cone bands, ringed planet |
| `archive` | history | newspaper block, wax seal, sloping band |
| `laboratory` | science | hexagons, molecule, terracotta triangle |
| `clinic` | medicine | cell circles, capsule, cross, travelling heartbeat |
| `circuit` | technology | stacked blocks, circuit lines with a travelling dot |
| `album` | biography | tilted prints with tape, photo corners |
| `deep_space` | space | indigo planet with orbits, small terracotta moon |
| `ledger` | economics | bar blocks, line chart, ledger block |
| `astrolabe` | history (from a user reference) | dark-vignetted parchment, a great engraved dial rising from the bottom edge that turns slowly, two corner dials drifting |

**New theme:** add a `Theme(name, label, [elements], paper_colour, seed)` in `themes.py` from the element vocabulary (`shape`, `terra`, `hline`, `vline`, `dots`, `orbiter`, `tracer`, `diag`). Keep big shapes off the centre, take the colours from the episode palette, give every element its own drift period (20–45 s). Show the user a board of themes and a 15 s preview before using it.

### 13. Sound effects

Effects are generated in code (`sfx.py`) and synced automatically: every preset and helper registers a sound event when it draws, with its time and screen position.

| Event | Sound | Registered by |
|---|---|---|
| `drop` | air swish, papery slap on landing | `drop`, `stack`, `Photo.place` |
| `slide` | friction rustle that slows with the sheet | `slide`, `unfold` (entry) |
| `unfold` | two crisp creases | `unfold` |
| `tear` / `reveal` | paper rip (fibre crackle) / slow gentle tear | `tear_reveal` / `mask_reveal` |
| `wipe` / `sheet` | quick rip / sheet sliding over | transitions `'lr' 'rl'` / `'up'` |
| `stamp` | descent hiss, wooden thud, rubber knock | `stamp_hit` |
| `flip` / `pageflip` | swish and tap / whoosh, rustle, flap | `flip` / `page_flip` |
| `assemble` | light taps as pieces lock | `assemble` |
| `type` | typewriter keys, one per letter | typed captions (`words(..., font=F_TYPE)`), `kicker` |
| `marker` / `swipe` | felt-tip scratch | `underline` / `tag` |
| `zoom` | soft low air swell | `Shot.zoom_to` |
| `shatter` | porcelain click, bright crackle, skittering bits | manual only (the teacup in Act 5) |
| `pin` | air whistle, soft tack into paper | `maps.marker`, `objects.pushpin` |
| `pencil` | dry graphite scratch | `maps.route`, `maps.border`, `Timeline.axis`, `charts.line_chart` |
| `whoosh` | air movement (no tonal sweep) | `circle`, `shape`, `zoom` transitions, `objects.spin_in` |
| `envelope` | flap lifting, letter sliding out | `objects.envelope` |
| `tape` | tape torn and pressed | `objects.tape` |
| `pop` | soft paper pop | timeline events, chart points, size circles |
| `beep`, `tick` | soft monitor beep, tiny click | manual only (counters, ticking clocks, letter-card hops) |

- **Manual cues** for things presets don't know about (marker circles, strikes, story sounds): `sfx('marker', w(cue(1, 'word')), x)` inside the scene.
- **Mix:** each sound is varied per event (seeded, deterministic), panned to its x position, summed at −13 dB, and ducked by 9 dB while the narration speaks. Target: effects about 20 dB below the voice (stem ≈ −37 LUFS against −16), loudest stamp peak ≈ −16 dBFS. The user found −10 dB under the voice too loud: keep effects subtle.
- `render_all.py` mixes them in automatically. `VOX_SFX=0` turns them off; `VOX_SFX_DB` sets the level (default `-13`; `-17` quieter, `-9` louder). The stem alone is written next to the mix as `mix.wav.sfx.wav`.
- **Add audio to an already-rendered act** without re-rendering the picture: `vox.collect_events(act.frame, act.END)`, `sfx.mix_into(narration_wav, events, out_wav)`, then mux with `ffmpeg -c:v copy`.
- **Sound must not contradict the story.** No flat-line tone when the patient survives, no gunshots for implied violence.

### 14. Craft: what separates an edited film from a generated one

Viewers forgive simple pictures; they leave when a film feels automatic. These are the tells, each seen on a real render, and the fix for each. `python SK/scripts/check_pacing.py` measures the ones that can be measured.

**1. Text that repeats the voice.** The strongest tell. On the first cut of *Histoire des armes*, 64 of 65 shots carried a label, most of them the narrator's own words in capitals ("PRESTIGE · STATUT · BRAVOURE"). The viewer reads what they are hearing and stops looking at the image.
- At least a quarter of the shots have **no text at all**: the image and the voice are enough.
- On-screen text adds something the voice does not: a name spelled out, a date, a place, a term, a number, a correction. It never transcribes a list the narrator is reading.
- One text element per shot, two at most (a headline and a caption). Three labels dropping one after another is a slide, not a shot.
- Sentence case for statements and captions; capitals only for short headlines (one to three words) and stamps.
- Type follows the language's own rules. French: a thin space before `? ! : ;`, « guillemets », the typographic apostrophe ’, accents on capitals (É, À), `IIᵉ` or "IIe siècle" set consistently. Arabic: checked by a native reader.

**2. Everything moves, all the time, the same way.** A slow push on every single shot, every print dropping with the same spin, every reveal on the same 0.3 s ease.
- One shot in four is **locked off**: no camera move, one element arriving, then stillness. Stillness is what makes the next move register.
- Vary how things arrive within an act: a drop, then something already lying there, then a slide, then a cut straight to a full-bleed image with no entrance at all.
- Break symmetry by hand: unequal rotations (−4°, +1.5°, −2°), uneven spacing, one print overlapping another, one element partly out of frame. Three cards evenly spaced in a row look machine-set.
- Give staggers an irregular rhythm (0.0, 0.25, 0.7 s), not a constant step.

**3. Effects as decoration.** A stamp on every date, a torn-paper special cut at every sentence.
- Per film: at most three stamps, one `spin_in`, two `flip`s, two letterboxes. Special cuts (`pageturn`, `circle`, `shape`, `zoom`) are for act changes and real turns; four cuts in five are plain.
- When in doubt, cut it. If removing an effect loses no meaning, it was decoration.

**4. Rhythm with no shape.** Shots that all last five seconds.
- Mix quick beats (2–3 s) with long holds (7–10 s) on the images that deserve them. No shot under 2 s. A shot over 10 s must change inside (a second image, a push to a detail).
- Let the film breathe after a strong line: hold the image one beat past the last word before cutting. Ask the user for 0.5–1 s of silence between narration clips at act changes; never trim the pauses they recorded.
- Build to the end: the last act is the simplest and slowest, and the final shot holds 3–5 s.

**5. The same image again and again.** The same sword print nine times in a grid, the same photo in five shots.
- An image appears at most twice in a film (a third time only as the planned callback). Need "many"? Show a real image that contains many (a hoard, a rack of swords, a relief of soldiers), not one print multiplied.
- Never reuse an image as a stand-in for something else (a Deccan sword playing "a ceremonial sabre").

**6. Images that look found, not chosen.**
- Crop to the subject. Cut museum objects out of their glass case and wall (or crop tight) so the object, not the display, is the picture; a rectangle of grey case around a small sword wastes the frame.
- Minimum quality: 1600 px on the long side for a print, 2400 px for a full-bleed plate. No watermarked or stock-site previews, no AI-generated "photos" of real things (the Pngtree drone was refused for both reasons).
- **The image must be the thing named.** A reconnaissance drone is not "un drone armé"; a 19th-century cavalryman is not a pre-Islamic horseman. If only a near match exists, tell the user and let them choose.
- **Caption what the image is** with `caption(s.hud, 'Lance VII, Schöningen, 1997', t, start, on_dark=)` (in `style.py`: small serif, sentence case, bottom-right by default, soft dark backing on photos, fades in with no sound): object, place, museum or date of the photograph, taken from its source page ("Lance VII, Schöningen, 1997", "Sabre de fabricant damascène, vers 1900"). These captions describe the image, so they may state facts the narration does not; everything else on screen still comes from the narration (rule 1). Captions are what make a film read as documentary rather than slideshow.
- Mark generated drawings honestly: `caption(s.hud, 'Illustration', t, start, corner='bl')` (or "Reconstitution"), so a drawing is never mistaken for evidence.

**7. Generated drawings that give themselves away.**
- At most three or four per film, all in one style from one reference, used where no photograph can exist.
- Check each one before accepting it: hands and fingers, the number of legs on animals, anachronisms (a curved sabre in the 6th century, stirrups, modern tack), repeated texture patterns, garbled lettering. Send it back with a one-line fix rather than hiding the fault with a crop.
- Role lines and glosses are facts too: a name card's role ("Hoplologue") and a term card's definition must come from the narration, not from general knowledge.

**8. Sound with no bed.** Voice and paper sounds over silence feel unfinished.
- Ask the user for a music track they have the right to use (or its name in a library such as the YouTube Audio Library), calm and without vocals. Lay it in with `python SK/scripts/music.py out/full.mp4 music.mp3 out/full_music.mp4`: about 14 dB under the voice, ducked further while the narrator speaks, faded in and out. The picture is not re-rendered.
- One change of music mood at most, at the film's turning point.
- Measure the final file (`ffmpeg -i out/full.mp4 -af ebur128 -f null -`): integrated loudness between −17 and −15 LUFS, or remix.

**9. No packaging.** A professional upload is more than the file.
- **End screen:** ask whether the user wants one; if so hold the last frame 8–10 s with the lower two thirds clear for YouTube's end-screen elements.
- **Chapters:** give the act start times as a ready-to-paste chapter list (first at 0:00), act titles written as short promises or questions, not labels.
- **Thumbnail:** one subject from the film, one contrast, at most four words; offer to set the words in the film's own typeface over the user's image so the thumbnail matches the video. Check it at 160×90 px. For the blue watercolour films, the channel has its own thumbnail style (section 28).
- **Description:** two lines that state the question the film answers, then the chapters; credits below (`CREDITS.txt`), never on screen unless asked.

**Run before every draft:** `check_empty.py`, then `check_pacing.py` (it also reads the act sources: more than three stamps, two flips, two letterboxes or one spin-in, special cuts on more than a quarter of the cuts, an image in more than three places, a print dropped in a loop, a kicker on the film's first shot, an act with real images and no `caption()`). Read its numbers aloud to yourself: the share of text-free shots, the spread of shot lengths, repeated environments. Fix the film, not the numbers.

### 15. QC before rendering

```
cd project && PYTHONPATH=SK/scripts:. python act1.py sheet out/act1_sheet.png 2 6 10 15 22
```

**First, no empty screens:** `python SK/scripts/check_empty.py 1` (or no argument for every act). It flags every stretch of 0.75 s or more where a shot shows only its ground; fix them all before the contact sheet. A shot must have something on screen from its first frame: the print the sentence is about, a line or diagram that draws in, the typed sentence, a label. Never leave the viewer on a bare background waiting for the cue word. (On *Histoire des armes* it caught exactly the three gaps the user found: 0:19, 0:30–0:34 and 0:38–0:41.)

**Look at the contact sheet.** Pick moments just after each reveal **and** moments mid-transition and mid-preset. Check for:

- cut-out leftovers;
- text overlapping a figure, running off-frame, or red text on a terracotta shape;
- marks (circles, stamps) still sitting on their words during camera moves;
- a black edge during a zoom (the background must always cover the frame);
- empty frames revealed by a wipe (use `ENTER` for elements present at the cut);
- **text near the frame edge during a camera push**: a name card or headline placed near the right edge on `s.top` is pushed off-frame by `s.camera(1.0, 1.05, ...)`; keep 120 px of margin at the end of the move, or push toward the text;
- **a word on screen before it is spoken**: every word, label and mark appears on its cue (`A.emphasis` now waits for its start unless `before=True`);
- **text over a dark plate**: black type disappears on a zoomed plate; use `tag(...)` (red label, or `bg=CREAM, fg=INK`);
- **missing glyphs**: Archivo Black has no `→` (it renders as a box); `÷`, `²`, `’` and `,` are fine. Write words instead of rare symbols;
- **glows on cream**: a cream or white glow is invisible on the paper; use a glow in the accent colour;
- **contrast**: run `python SK/scripts/palette.py` after changing a palette. Accent text on light grounds and light text on accent labels pass only as large text (in `editorial`, terracotta on cream is 3.4:1), so accent-coloured text stays large (≥ 40 px) and never carries small captions;
- **pale objects on cream** (tape, envelopes, sticky notes, paper cards) need a darker edge or a shadow, or they vanish: tape uses a tan tint with ruled edges;
- **objects that move out of something** (a letter leaving its envelope, a card from a pocket) must stay on screen at every frame; check the start, middle and end of the move;
- **chart values that are not narrated** must be labelled as illustrative, or not shown at all;
- **invented names** (newspaper mastheads, signatures) must not be a real publication or person;
- **after changing the engine**, render one frame from every existing act to prove nothing broke:
  `python -c "import importlib;[importlib.import_module(f'act{n}').frame(5.0) for n in range(1,7)]"`;
- **the same print twice in one frame**, or an image already used twice in the film (Craft 5);
- **an image that is not what the narration names**, or a stand-in passing as the real thing (Craft 6);
- **a caption or label in the wrong language convention** (missing accent on a capital, straight apostrophe, no space before `?` in French);
- anything on screen the narration does not say, image captions excepted (Craft 6);
- **marks on the right detail:** before ringing signs on a plate, grid a crop of it and check what each sign is (on the Narmer macehead the « birds » are the tadpoles, the forked stem is the lotus, the kneeling figure is Heh; the first rings were on the wrong signs);
- **glyphs the faces lack:** logic and math symbols (∀ ∃ ∧ ∨ ∈ ⊂ ∅) are missing from the bundled fonts; use a system font that has them (FreeSerif) with a plain fallback;
- **a negative number used as a seed** crashes numpy (BC years on a timeline): use `abs()`.

Fix, re-check. Show the user sheets or a draft per act and get approval before moving on.

### 16. Render: Claude renders the final, in this session

```
cd project && python SK/scripts/render_all.py --acts 3 --draft   # review render of one act
cd project && python SK/scripts/render_all.py                    # FINAL: CRF 12, slow, 320k AAC, all acts
```

- **Run renders in the background** (Bash `run_in_background`) and wait for the completion notice; don't poll with sleep. Background jobs may start in the repository root, not the project folder, so always set the project explicitly: `VOX_PROJECT=/abs/path/to/project python SK/scripts/render_all.py --acts 1 --draft` (without it the render fails with `act1.py` not found). Measured on 4 cores: a 40–60 s act drafts in 7–10 min alone; two acts in parallel (`--acts 1 2`) take about 21 min together, so render one act at a time while reviewing and batch only the final.
- **Don't chain renders with a background waiting loop** (`while ! grep Done ...; do sleep; done; render`). On the Hawking film the waiter died silently at its time limit and two acts never rendered. Start the next render yourself when the completion notice arrives, or render several acts in one `render_all.py --acts ...` call.
- **Before telling the user a render is running, check it is**: `ps aux | grep render_all` and look for the output file.
- **Cost of the heavier tools** (4 cores): a held map view is about 16 ms because frames are cached, but a zooming map is about 0.6 s a frame, so keep map zooms to 1.5–2.5 s. Transitions add about 0.3 s per frame while they run. Plan longer renders for map-heavy acts.
- **Demo reels without narration:** `vox.collect_events(frame, END, step=0.25)` then `sfx.build_track(events, END, None, level_db=-9)`, and mux with `ffmpeg -c:v copy`. Without a voice to duck under, −9 dB keeps the effects audible.
- **Draft of the whole film:** `out/acts.txt` lists the act files; `ffmpeg -f concat -safe 0 -i out/acts.txt -c copy out/full_draft.mp4` joins them losslessly. An act whose audio was remixed separately (e.g. `act1_sfx.mp4`) can be copied over its act file first.
- **Act drafts, one at a time, and hold:** render one act (`--acts N --draft`), check it (duration, loudness, a few frames), send it, and **render nothing else until the user approves it** (the user's rule on *Les très grands nombres*: « hold the rendering till I approve »). Send the intro (act 0) and act 1 together, as they play. Before each act, audit its images with the user (a table: image, the line it illustrates, keep or replace) and only then render.
- **Stopping `render_all.py` kills the act it is rendering mid-file** (act 1 came out 10 s long): stop only the scheduler and the acts not yet wanted, or re-render the interrupted act from scratch (`rm -rf out/_work_actN out/actN.mp4`).
- **Re-render the intro when act 1's first frame changes:** the intro's exit reveals act 1's first frame, so act0.mp4 keeps the old image (the user spotted the replaced Wikimedia miniature still there).
- **Final:** all acts, CRF 12, joined losslessly into `out/full.mp4`, narration mastered to −16 LUFS. Check the duration with ffprobe, measure the loudness of the joined file (`-af ebur128`; −17 to −15 LUFS, the first final of *Histoire des armes* came out at −17.1), spot-check frames, then send it. If the user supplied music, run `music.py` on the joined file and send that version.
- **Delivery (sizes and limits, *Les Anunnaki*).** A file sent in the chat must be under 400 MB, and the full-quality master runs at about 275 MB a minute (5:21 = 1.47 GB), so the master itself never goes through the chat. YouTube re-encodes every upload, so send it an upload copy at its recommended bitrate instead: `ffmpeg -i out/final/FILM.mp4 -c:v libx264 -b:v RATE -maxrate RATE -bufsize 2*RATE -preset slow -pix_fmt yuv420p -c:a copy -movflags +faststart out/final/FILM_upload.mp4`, with RATE = 8M when that stays under 400 MB (up to about 6 minutes), else the largest rate that fits, `RATE = 380 MB × 8 / seconds − 0.4 Mbit/s` for the audio, never below 4M (about 12 minutes). During the work: every act as a draft (acts are short), the whole film as a 720p preview under 400 MB. GitHub releases are refused in cloud sessions (« Creating, editing, or deleting releases is not permitted for this session type »), so they are not a way out. A film too long for 4 Mbit/s in 400 MB (over about 12 minutes) is still rendered here and goes to Google Drive and YouTube directly from this machine (sections 23 and 24, done on *Samouraïs*, 42:48, 15.5 GB); no Kaggle notebook is needed.
- **Files over 100 MB** stay out of git. Send them directly.
- **One act at a time for long acts:** two acts rendered in parallel ran out of memory and killed the 86 s act 5 on *L'histoire de GTA*; use `--parallel 1` for the final (85 min for 6½ minutes of film at CRF 12).
- **The upload limit for sending a file to the user is 400 MiB.** A 6½-minute final at CRF 12 is about 410 MB: send a copy re-encoded at CRF 15 (`-c:v libx264 -preset slow -crf 15 -c:a copy`, ≈ 330 MB, no visible difference) and keep the CRF 12 master in `out/`.
- **Preview one scene with its voice** instead of re-rendering an act: render frames of `frame(t)` for the scene's time range and mux the clip's wav (`ffmpeg -f rawvideo ... -ss T0 -t D -i audio/N.wav`). Takes 1–2 minutes; sound effects are missing, say so.

### 17. Channel branding and calls to action

The channel stays recognisable in every film; each film keeps its own identity. `brand.py` holds the system, `brand/brand.json` the channel's settings, and each video overrides any key in `episode.json` under `"brand"`.

**The logo (AX Lab).** `brand/logo.svg` is the transparent wordmark (orange #F55200 « AX », cream #F6F1EA « Lab »), `brand/logo_tile.svg` the official square on #2B2A2A; both were vectorised from the official image (`brand/source/`) by tracing each flat colour with potrace from a 4× mask, not redrawn: rendered back at source size they match it to 0.035/255 mean difference. The plate behind the wordmark on grounds where « Lab » would not read is the tile's own #2B2A2A (`logo.plate_color`), so the logo then appears exactly as its official tile. The official file is used as supplied: rendered by cairosvg at the exact pixel size of each use (sharp at any size, transparency and proportions kept), never redrawn, recoloured or distorted. Official variants for dark or light grounds go in `logo.on_dark` / `logo.on_light`; without them a soft paper plate sits behind the logo wherever logo and ground are too close in tone. **Until `brand/logo.svg` exists, real renders draw no branding at all**: a placeholder can never reach a film (the demos alone show `brand/placeholder.svg`, marked LOGO).

| Element | Function | Use |
|---|---|---|
| Watermark | drawn by `overlay()` | small (112 px), top-right, 62 % opacity; `from: after_intro` (default) holds the corner from the film's first frame, where the intro's logo glides into it (`after_hook` waited for act 1 to end and left the corner empty: the user noticed); hidden on `bleed`, `accent` and `charcoal` shots and while a CTA is up; fades only where its visibility changes |
| Logo reveal | `reveal(layer, cx, cy, width, t, start, style=)` | `mask` (a clean wipe behind a moving edge), `scale` (0.94 → 1 settle), `assemble` (four fine rules close in); optional `hold` then a gentle exit |
| Signature | `signature(layer, x, y, t, start)` | the brand's mark: a fine rule that draws, a small square at its end; under the logo, under the subscribe message |
| Subscribe | `cta_subscribe(...)` | logo, channel name if set, a quiet button pressed once (it turns to « Abonné » with a drawn tick), a bell that rings twice |
| Like | `cta_like(...)` | an outlined thumb that fills with the accent once, one short line that fits any video (« Un j’aime aide la chaîne »); never a line about « this story », and no story element on the thumb unless the user asks (both were rejected) |
| Comment | `cta_comment(..., question=)` | a speech-bubble card with the video's own question, revealed line by line |
| Share | `cta_share(...)` | three nodes whose lines draw out; one short line |
| Next video | `cta_next(layer, box, ...)` | the thumbnail (or a quiet placeholder), a frame drawn around it, « À voir ensuite », the title |
| Outro | `outro_scene(t, D)` | the end screen, as a Shot |

**CTA style `marker` (channel default, `brand_cta.py`).** The CTAs speak the intro's and the film's language rather than a platform's: the subscribe button is drawn by pen and coloured in by marker in the channel's orange (#F55200, `colors.cta`), and at the press the hatching closes into solid colour, the button dips, the first two notes of the sting sound (`brand/sting_tap.wav`), « Abonné » appears and its tick is drawn by pen, the bell rings twice; it arrives as a paper tab sliding in from the frame's edge and leaves the same way. The like card is a clipping dropped and taped on the desk, its thumb drawn and coloured in; `cta.like.motif` (a small RGBA image in `episode.json`) lets one element of the film's own story drop onto the thumb (the grain of wheat in *Les très grands nombres*). Words are few and set apart: the reason in the serif, the verb in small caps in the channel orange. Each mid-film card goes in the frame's quietest corner (`quiet_corner`: fine detail and anything that differs from the plain ground, measured on the actual frame) and lives from the start of the narration's pause to its next natural pause (2.4–3.5 s, `min_dur` / `max_dur`). **No comment question and no pinned comment** (the user, *Les Anunnaki*: the voiced outro replaces them): `cta.comment.enabled` and `outro.comment_card` are off by default, so the end screen opens with the logo, which glides into the subscribe circle after 1.8 s; `brand.write_pinned_comment()` writes nothing. `cta.style: "paper"` keeps the earlier cards.

**Placement is read from the narration** (`plan()`, printed by `python SK/scripts/brand.py`): nothing during act 1 (the hook plays clean); a mid-film CTA (the like card by default) only in a real pause of the narration inside 38–72 % of the film, never within 6 s of an act opening and never in the last act; the subscribe CTA and the comment question in the outro, after the narration has ended. Explicit times in the config (`"at": 212.5`) win. Different films get different schedules; none is forced.

**The comment question is written per video**, specific and connected to the subject (`brand.cta.comment.question`), in the video's language: « Et vous, jusqu’où arrivez-vous à compter avant de penser simplement « beaucoup » ? » for *Les très grands nombres*. Without one, a question shaped by the identity is used, then the generic one. All CTA texts are in `brand.json` `"text"` per language (fr, en, ar); Arabic is checked by a native reader.

**The intro** plays before the narration, as `act0.py` in the project (`SHOTS, END, CLIPS = brand.intro_act()`; `render_all.py` renders it first and joins it before act 1; a segment with no clips gets silence). `intro.style`:
- `color_in` (default, `brand_intro.py`, 5 s): on the logo's own #2B2A2A with fine grain, a soft vignette and a barely-there drift, a pen travels each contour of the SVG's own paths with an ink dot leading it (a tick as each starts); tapered marker strokes with their own pressure, denser where they overlap, colour « AX » then « Lab »; on the sting's chord (2.86 s) the hatching closes into the exact official logo, it settles 0.985 → 1 and one soft light sweep crosses it; the signature draws under it in the logo's orange; the camera pushes 1.00 → 1.04 and settles on the resolve. Exit (`intro.exit`, channel default `glide`): `tear`, a torn-paper wipe into the film's first frame, or `glide`, the logo glides to the watermark's corner and size over that frame (its dark plate fading in on light grounds), then fades. `act0.py` passes act 1's first frame (`act1.frame(0.05)`). Stroke spacing, width and angle are in `brand.json` `intro`.
- `card`: « Une histoire présentée par », the official tile, a rule drawing down and the video's title (`episode.json` `title`) sliding out from behind it.

**The channel's sonic signature.** `brand/sting.wav` (4.6 s) and `brand/sting_short.wav` (2.6 s), composed in code by `brand.compose_sting()` (no samples, no rights) and normalised to −18 LUFS: under the intro a pad breathes in while the outlines are traced, a felt-piano motif rises D–F♯–A–D as « AX » is coloured, answers E–A–C♯ as « Lab » is coloured, and a D major add9 chord blooms with a low D and a glass bell when the logo resolves. The short version (the answer and the bloom) plays under the outro's logo reveal, so every film opens and closes on the same motif. They are mixed at full level (`music.intro_gain`, `outro_gain`); `music.py` starts the film's music bed after the intro (`--start`, default the intro's length when the project has `act0.py`). Regenerate after changing the motif: `python SK/scripts/brand.py --sting`.

**The voiced outro (every film, before the end screen).** The user's own recording, the same in every video: `brand/outro/fr/1-4.wav` (+ `.txt`), « Et si vous souhaitez continuer à explorer… partager nos vidéos… », « Chaque abonnement, commentaire et partage… », « Mais ne vous sentez pas obligés… si nombreux », « Merci d'avoir regardé. » (≈ 30 s). It is its own last act, after the story's last act: copy the four clips into `audio/` as the next clip numbers, run `python SK/brand/outro/make_drawings.py assets` (line drawings O01-O05 and `assets/outro_seeds.json`, the marker colours, loaded into `marker.SEEDS`), and copy the *Les Anunnaki* `act6.py` as the template (renumber its CLIPS, put its POS after the last drawing and its first camera key on the last view). On the board: held on the story's last drawing while « continuer à explorer » is said; down to a screen sending arrows to three people on « partager »; straight up to a row drawn one per word, the subscribe button in the channel orange (`cta` marker ink), a speech bubble, the share arrow; a close-up on the subscribe button on « soutenir cette chaîne »; straight down to a crowd on « si nombreux »; « Merci d'avoir regardé » written under it; then `brand.outro_scene` as the last shot (`SHOTS = [(0, BOARD.scene), (cue.total + 1.2, brand.outro_scene)]`). Never edit the recording.

**The end screen** (8–12 s, default 10) follows it:
```
SHOTS += [(cue.total + 0.4, brand.outro_scene)]
END = cue.total + 0.4 + brand.outro_seconds()
```
It takes the video's ground (`outro.env`, default the identity's paper) and palette; only the logo, signature and type are the channel's. Layouts adapt to the recommendations available: `split` (two slots stacked right, logo and messages left), `feature` (one large slot), `centered` (no slots). The slots are 16:9 at about a third of the frame, the size YouTube's video elements take; the subscribe element gets a circle with the logo; nothing essential sits inside a slot, the circle, or the bottom tenth (player controls). `brand.write_endscreen()` writes `out/endscreen.json` with every rectangle in pixels and percent, to place the elements in YouTube Studio exactly over them.

**Sound and voice.** CTA sounds are the engine's own (`tick` on the press, `pop` on cards, `reveal`, `pencil` on slot frames), at 60 % of their usual level; `"sounds": {"enabled": false}` turns them off. No CTA is ever spoken unless a recorded line is configured (`"cta": {"voice": {"like": "audio/cta_like.wav", "outro": "audio/cta_outro.wav"}}`); a voiced mid-film CTA is only placed in a pause long enough to hold the whole line, so it never talks over the narration.

**Demo:** `python SK/examples/demo_brand.py out/brand [--reel]` renders the watermark on a frame of the film, the three reveals, the subscribe CTA, the comment/like/share cards, the three outro layouts on three grounds, and with `--reel` a 30 s reel with its sounds.

### 18. Remotion: the React engine, called through its own skills

The Python engine stays the main pipeline (identity, scenes, presets, sound, checks, renders).
Remotion is an optional second engine for an act or a scene the user wants rebuilt in React:
spring physics, `TransitionSeries` cuts, SVG strokes, Studio preview. Its official agent skills
are installed in the repo (`.claude/skills/remotion-*`).

**When to call it:** only when the user asks for Remotion, or approves a Remotion version of a
scene after comparing it with the Python one. Never switch a whole film without asking.

**How:**
1. **Load the skills first:** `Skill remotion-best-practices` (the router), then `remotion-markup`
   before writing React and `remotion-render` before rendering. Follow them: animations driven by
   `useCurrentFrame()` / `interpolate()` / `spring()` (never CSS transitions), `staticFile()` for
   assets, `@remotion/fonts` `loadFont()` for the film's typefaces, `<Audio>` from `@remotion/media`.
2. **Scaffold once per project:** `npx create-video@latest --yes --blank --no-tailwind remotion`
   in the project folder, then `npx remotion add @remotion/transitions @remotion/fonts @remotion/media`.
   `node_modules` stays out of git.
3. **Export the act's material from the Python engine**, so both engines share it:
   `python SK/scripts/remotion_export.py N remotion/public/aN --film out/final/film.mp4`
   writes every ground of the identity, the fonts, the logo, the act's soundtrack cut from the
   finished film (voice, effects and music as approved; without `--film`, the narration alone),
   the word timing and the palette. Act-specific images (drawings, prints, the board) are saved
   by the act's own code (`act1.PAINT_CARD.save(...)`).
4. **Cue on words** with `templates/remotion/cues.ts` (copy it to `src/`):
   `const cue = makeCue(words); Math.round(cue(1, 'demande') * fps)`. Same matching as the
   Python `cue()` (accents folded, nth occurrence, elisions by the second token).
5. **Keep the act's timing exact:** in a `TransitionSeries`, give every scene except the last a
   duration of (its shot length + the transition's frames), so each cut still lands on its word
   and the act keeps its length; the composition's duration is `Math.round(cue.end * fps)`.
6. **Render with the machine's Chromium:**
   `npx remotion render <Id> out.mp4 --browser-executable=/opt/pw-browsers/chromium --crf=16`
   (stills: `npx remotion still <Id> f.png --frame=N --browser-executable=...` for the contact
   sheet). Check duration and loudness as for any act, send it beside the Python version, and let
   the user choose.
7. **Licence:** Remotion is free for individuals and companies of up to 3 people; above that a
   company licence is needed (`Skill remotion-license`). Say so the first time.

**What Remotion does not have out of the box** (rebuild it when the user wants the paper feel):
torn-paper cuts (a custom presentation that masks with a jagged edge), paper shadows that grow
with the lift, pen strokes with tremor (SVG paths with a seeded wobble). Worked example:
`videos/grands-nombres/remotion/src/Act1.tsx` (act 1 of *Les très grands nombres*).

### 19. The infinite canvas: one board drawn by one pen

Built on *L'histoire du sel* (4:51, 5 acts, 13 clips), entirely from the user's notes, then used for *L'histoire de l'épée* (4:34, `videos/histoire-epee/`) and *La traite atlantique* (5:50, 6 acts, 14 clips, `videos/traite-atlantique/`). Use it when the user asks for a "board", "infinite canvas", "whiteboard" or "drawn" film.

**Default since *La traite atlantique*: the directed camera.** Copy `examples/himiko_board.py` (as `board.py`), `himiko_plates.py` (as `plates.py`), `traite_ta.py` (as `ta.py`) and, for a coloured film, `himiko_marker.py` (as `marker.py`) into the project (the himiko files are the traite engine with the additions of section 21; `traite_board.py` and `traite_plates.py` stay as the previous version) and build every act like `examples/traite_act1_directed.py`: positions placed by hand as one composed spread per act (`BD.LAYOUT.update(POS)`), and a `BD.Camera(KEYS)` with one move per sentence passed as `Board(cam=...)` (« A directed camera » below). Do **not** use the stop-to-stop travel (each drawing in its own view, the camera hopping from one to the next with a push) unless the user asks for it: the user called it the « static old animation ». `sel_board.py` and `sel_plates.py` are the original engine, kept for reference only.

Besides the directed camera (`Camera`, `Entry.depth`), the engine (`traite_board.py`, `traite_plates.py`, `traite_ta.py`) adds the slow push from landing (`PUSH`, `NOLOCK`), a push into a detail (`Entry.zoomin`), per-act colour grading (`Board(mood=...)`), fixed framings (`keep_at`), per-entry travel time (`fixed_pan`), text helpers placed by meaning (`side`, `over`, `big`, `under`), one-pen chaining that never writes before the word (`chainer`), and the red storybook mode (section 20). `traite_act4.py` is a full act built with them.

**The look**
- **One drawing style for the whole film**, generated in ChatGPT from one reference: a black ink sketch, one subject per image, on plain white (`examples/sel_PROMPTS.md`, reference `sel_style_reference.png`). Approve G01 alone first, then attach G01 to every later prompt. Check each drawing for period errors (fleurs-de-lis on a British crown, hard hats in 1900, a modern bulldozer) and send a one-line fix.
- **Lines only, no fill.** The white of the drawing becomes transparent; the ink sits on the parchment (`cutout.ink_image(..., backed=False)`). The user rejected a white fill they had not asked for.
- **Maps are drawn in code** from the bundled Natural Earth data (`sel_make_maps.py`): whole outlines only (a cropped coast reads as "not finished"; a close-up gets a frame, like an atlas inset). Place names are not in the image: the pen writes them.

**The pen**
- **One pen, one place at a time.** The ink is thinned to centre lines, the pen follows one line to its end, lifts, and goes to the nearest unfinished line (`plates._order`). Drawing several places at once was refused.
- **Words are handwritten by the same pen, left to right, letter by letter** (`board.write`, `_order(..., write=True)`). Never a typed word appearing.
- **The scratch sound follows the pen exactly**: a 10 ms on/off gate built from the pen-down spans, silent while the pen lifts. Mix it far under the voice (stem about −37 LUFS; the user said "too loud" twice before that).
- An intro that borrows act 1's first frame must not keep act 1's sound events (save and restore `style.EVENTS`).

**The camera and the board**
- **No cuts.** The camera travels across one parchment board with a faint drafting grid that moves with it; each drawing has a fixed place (`LAYOUT`), so earlier drawings stay where they were drawn.
- **Layout (superseded by rule 58: the Himiko spread, no options):** on *L'histoire du sel* the user was shown options as whole-board previews (`layout_options.py`). On this film: a compact random walk (each next drawing a neighbour, any direction), then spread ×1.4 ("too compact").
- **One drawing per view, at full size** (about 1,300 px wide). Two or three drawings framed together "look small" and "too many in one scene". When a sentence is too quick for its own view, leave that drawing out rather than squeeze it.
- **The camera sets off on the sentence's first word and lands about 1.2 s after it**; each drawing then has at least 1.4 s of pen. Measure every view's time on screen before rendering and fix the ones under 2 s.
- **A gentle push while the pen draws** (5 %), so text beside the drawing stays in frame.
- **The ending**: a short hold (about 1.5 s) on the last drawing after the last word, then the outro. *L'histoire de l'épée*: « the zoom at the end has no meaning and it was too long » (a 3 s move in plus a 3 s hold were cut); a move at the end must show something new, or there is none.
- **Every act opens at rest** on the previous act's last drawing; the travel starts on screen and the pen starts only once the camera has landed (`board.py` forces `arrive >= pan + 0.1` for an act's first drawing). Starting an act mid-travel made the first drawing « slide into the frame ».
- **Drawings that are cut leave holes in the layout.** When a clip is removed after the layout is fixed, regenerate the layout without its drawings, or the camera glides over empty parchment.

**Marks and words**
- **Only the most important words**: a place, a date, a term, a formula the narration names (here: Parc national Olympic, NaCl, Na, Cl, il y a ~11 000 ans, Chine, Hallstatt, the taste words, ?, Sahara, salaire, au-dessus du sel / en dessous, 1930, Dandi, production / prix, 1911). Everything else was cut as too much.
- **Words go around the drawn part, never on it**: position them against the ink's own bounding box, not the image's (`frac='ink'`), and give each drawing a canvas larger than the screen (`CW, CH`) so a word beside a wide drawing is not clipped.
- **Pen marks only where they explain**: a dashed route for a journey, a dashed divide (the banquet table), a curved tapered arrow for a cause. No circles or highlights for decoration. **Never an arrow from one drawing to another** when each drawing has its own view: it gets cut off.
- A chart is used only when the narration states a trend (production up, price down), drawn as two hand curves with no numbers.

**What *La traite atlantique* changed** (the user's notes, Nov 2026; these override the list below where they disagree):
- **On-screen words carry the information, not labels.** « You're putting on the screen texts that are not that important, and you're ignoring the important texts. » Show the dates, numbers, names and claims the narration states (« fin XVe – milieu XIXe siècle », « + de 10 millions d'Africains », « 3 continents », « armes, rhum » / « captifs »), never a caption naming what the drawing already shows. Place each by meaning with `side`, `over`, `big` (the key number) or `under` from `traite_ta.py`.
- **Layout (superseded by rule 58: the Himiko spread, no options).** The timeline row layout was rejected (« I don't like how the scenes are arranged »); of the previews from `traite_layout_options.py` the user chose D, a free walk, spread ×1.6, with larger framing (`ZOOM = 0.90`). Do not show layout options any more.
- **No pull-backs.** « After act 1 there is a zoom out. Delete that. » Do not add a pull-back over the board unless the user asks.
- **No pen marks** (rings, underlines, ticks around the drawings): « No need for pen marks. » Keep only the motif (the dashed route) and the words.
- **A very slow zoom in on every view, starting the moment the camera lands**, not when the pen finishes: linear from landing to the next travel, 8 % (`PUSH = 0.08`, `NOLOCK = 1`, no view locked off). The user approved it from a 15 s sample before it went into the film.
- **A per-act mood**: a light grade on the whole board (brightness, warmth, saturation) that cools and darkens for the crossing and the losses and lifts slightly at the end (`Board(mood=[(t, (b, w, s))])`).
- **Close the loop**: the last drawing (free hands, G44) is placed beside the first (bound hands, G01) and the camera ends framing both (`keep_at`).
- **Quick hops** (`fixed_pan = 0.9`) when a sentence names several things in a row, so each view's words still finish before the camera leaves.
- **Merged regions on maps when the user asks**: Morocco was drawn with Western Sahara inside one outline at the user's request (`tools/make_maps.py`, M06). Ask, do not decide.

**A directed camera (« infinite canvas documentary »), the default** — the user's brief after *La traite atlantique*: the pen still reveals every drawing, but the camera explores the board like a large illustrated book, with varied compositions and moves that tell the story. Worked example: `examples/traite_act1_directed.py` (act 1, 34.5 s), engine `examples/traite_board.py` (`Camera`, `Entry.depth`).
- **Compose the act as one spread**, not one drawing per stop: set positions by hand (`BD.LAYOUT.update(POS)`) with varied sizes (the hook large, a globe small and far off, a large map with a small ship on its ocean, a ledger with plants in the foreground), close enough that each travel crosses drawings, not empty parchment. Enlarge the drawing canvas for big pieces (`BD.CW, BD.CH`).
- **One camera move per sentence, each with a reason**, written as keys `(t, x, y, zoom, mode)` on the narration's words (`BD.Camera(KEYS)`, passed as `Board(cam=...)`): `'go'` is a travel eased in and out that comes to rest, `'drift'` a slow linear push, pull or pan while the narrator speaks. On act 1: one slow pull back from the hands to the world (« à travers le monde »), go to the globe then push, go to the map then push while the triangle and the number appear, pan west with the caravel (« aux Amériques »), one pull back over everything drawn (« ces répercussions »), go down to the ledger then pan across it.
- **Rejected: a smooth curve through many keys, rotation, and zooming in then out.** The first version ran a Catmull-Rom curve through 20 keys with small rotations and a dive into the globe: « Camera movement is too random, and it's zooming in and out… It's not following or giving a story. It's just shaking. » A curve overshoots between keys; keep to straight eased moves, one direction of travel across the act, and at most one change of zoom direction per sentence.
- **Rejected: a single level line, and up-down alternation without a reason** (*Les Anunnaki*, act 1). Drawings placed on one row with alternating heights read as « the camera direction is just going in zigzag »; flattening them to one row with straight rightward hops and a push on each was not wanted either: « I want the camera direction like the one in Himiko. » The model is `examples/anunnaki_act1.py` (the same spread as Himiko's act 1): **two rows, composed by hand**, the camera moving right across the act and going up or down **only on a word that motivates it** (up to the city on « bâtir », down into the temple for the worshippers, up to the map on « où », down into the dig on « déterrées »); never two vertical moves in a row without a reason. Neighbours sit 1 300–1 900 board units apart, their edges showing at the frame's sides. **Drifts are pans as often as pushes**: across the city from temple to fields, from the scribe to what he counts (x changes by 250–350 during the sentence). Aim the camera 30–60 units toward the side that carries a word (`over` → up, `under` → down) so the word is never cut by the frame.
- **Parallax only for a foreground object** (`Entry.depth = 1.10`, plants beside the ledger); everything the camera centres on stays at depth 1.
- Borrowed drawings from later acts (the caravel, the cane) must then be removed from those acts.

**The next board film: the improvements to make from the start** (the user's choice after *L'histoire de l'épée*, 4:34, 5 acts, `videos/histoire-epee/`). Plan these in the storyboard, show a preview of each before rendering:

1. **The layout tells the story.** Not a random walk: the board is a **timeline**, the camera always moving forward in time (left to right, a new row per era or per act), so every travel means "later". The last act gets its own row or region, so the ending feels like another world. Generate the layout from the act and era of each drawing (`tools/make_layout.py`), and regenerate it if a clip is cut.
2. **(Withdrawn: no pull-backs, rule 58.) Two or three short pull-backs over the whole board** at the film's turns (end of the first part, the turning point, the end): 2 s each, enough to see the history stacked up; never a long zoom.
3. **One visual motif is the spine of the film**, introduced in act 1 and transformed in every act (on *L'histoire de l'épée*: the dashed distance line between the one who strikes and the one who is struck, short at arm's length, longer with the rifle and the gun, leaving the frame with the drone, ending on no one with the machine). Plan where it appears in each act before writing the prompts, and leave empty space in those drawings for it ("in the left half of the picture, the right half left empty"). The `distance()` extra in `videos/histoire-epee/act4.py` draws a mark inside a drawing's own canvas, so it moves with the drawing; it must end inside that drawing's view, never in a neighbour's.
4. **One accent ink, for the motif only**: the identity's accent (oxblood in history) for the motif's marks and the key « ? », everything else in the brown ink. One colour on brown makes the motif impossible to miss.
5. **Vary the pen's rhythm**: simple objects drawn in about 1 s, key images (the hook, the turn, the last drawing) in 5-6 s; not every drawing in the same 3 s (`Entry(max_dur=)`, `dur`).
6. **Two drawings on one view only where the narration compares them** (spear and stag, rifle and drone), with a pen mark between them inside that view; otherwise one drawing per view.
7. **Lock the camera off on one drawing in three**: no push, the pen as the only movement.
8. **Write the hook and the last drawing first and best**: the opening drawing is a tight, dramatic composition (a face, a gesture), and the last drawing visibly answers it (on the same view as the motif's first appearance, or side by side with it).
9. **The motif has its own sound**: a slightly different scratch for the dashed line, a soft tap per dash, a low tone when it leaves the frame; still far under the voice.

### 20. The red storybook style: colour illustrations on a red board

Started on *La traite atlantique* (act 1 rebuilt, Nov 2026) from the user's master prompt and the Neanderthal reference (`examples/storybook_PROMPTS.md`, `storybook_style_reference.png`). It keeps the infinite-canvas engine of section 19 (one board, camera travels, words on their spoken word); only the board, the drawings and their entrance change. Switch it on with `VOX_BOARD=red` on every command (`traite_board.py`, `traite_plates.py`, `traite_ta.py` read it), so the parchment version of the same film still renders.

**The board**
- **Red distressed screen-print paper, drawn in code** (`storybook_red_board.py`), matched to the user's reference by measurement: red channel mean about 142 (1 % 103, 99 % 185-193), green and blue near zero, and the fine-detail level (mean neighbour difference about 8-9) within 10 % of the reference. It is built from tens of thousands of short brush strokes (mostly horizontal), sparse pale scratches with a wobble, flat patches through `tanh` (not cloudy noise), and a darker ragged border with pale flecks along each side. Blurred value noise looked like cloth and smoke, and ridge noise drew loops: both were rejected by eye.
- **On the moving board it is a seamless tile** (`--tile`, 3000 px): blend the texture with itself shifted by half, **one axis at a time** (a 2D product weight leaves a seam along the centre lines), keeping only the deviations from the mean, so neither brightness nor contrast changes where the copies meet. Never mirror the tile: the mirror line shows.
- **Ivory words and motif** (238, 226, 200) on red; the old dark-brown ink is unreadable there.

**The illustrations**
- **Flat colour on transparency, one subject per image**, from the master prompt. Put them in `assets/red/G01.png` …: in red mode a drawing found there replaces the ink one and is shown as painted, transparency kept (`plates.Drawing.colour`).
- **Old ink drawings can stand in** on the red board: in red mode their lines turn near-black (14, 8, 6) with denser alpha, which reads clearly (the user's first test before the new drawings came).
- **People of African descent keep dark brown skin**, whatever the master prompt says about pale parchment faces (rule 31). Say so to the user when giving the prompts.

**The entrance: not the pen.** Drawing a colour illustration along its shape with the pen order « is not working for these illustrations » (the user). Show a short reel of entrances on one illustration first (`storybook_anim_test.py`, 4 s each) and let the user choose:
1. **Cut-out drop**: lands like paper, shrinking 18 % with a few degrees of turn, its shadow tightening.
2. **Screen-print passes**: dark key, mid tones, light colour, each layer sliding in slightly off register (the most faithful to the master prompt).
3. **Grain dissolve**: the colour soaks in through the paper grain, top to bottom (the quietest; suits grave moments).
4. **Pop-up puppet**: folds up from its base, then sways (playful; avoid on grave subjects).
The slow push from landing (section 19) keeps every view alive after the entrance.

### 21. Board additions from *Himiko*: the illustrator's pen, light paper, a colour motif, felt-tip marker

Built on *Himiko, la reine chamane du Japon* (French, 22 clips, Nov 2026, `videos/himiko/`), all from the user's notes. Engine: `examples/himiko_board.py`, `himiko_plates.py`, `himiko_marker.py`; model act `himiko_act4.py`.

**The pen draws like an illustrator, not a gap filler** (`plates._order_artist`, on by default, `VOX_PEN=centre` for the old order). The user: « the drawing effect is not happening realistically, it's just filling gaps. » The new order:
1. **Silhouettes first**: the ink is closed (binary closing, 5 iterations), the outer contours are traced with `find_contours`, and the ink within 3 px of a contour takes the contour's time;
2. **then the long lines** (skeleton strokes of 24 px or more: folds, features) at full speed, nearest free end first (`_greedy`, a cKDTree);
3. **then the hatching** (short strokes) 2.2× faster.
Show it as a side-by-side preview (old order left, new right, `pen_compare`) before re-rendering. The order is cached in `out/_drawon/*_art.npz`; delete a drawing's cache files when its image is replaced. Known limit: dense buildings (fences, posts) still appear in pieces during the second pass.

**Light parchment for contrast** (`VOX_PAPER_LIGHT`, 0 = the identity's parchment, 1 = warm white): the user found the drawings « not contrasted enough » on the history parchment; from samples A–D they chose B (0.45): the paper blended toward (251, 248, 241), the grid weakened by 1 − 0.45 k, the vignette by 1 − 0.5 k. Always show samples first.

**One colour motif in the accent ink**: the sun of the « Fille du Soleil » (`board.sun(fx, fy, r, at, dur)`), drawn ray by ray in oxblood on its spoken word, over the drawing (in a mirror, above the palace, above the queen). *Les Anunnaki* uses the star **dingir** instead (`board.star(fx, fy, r, at, dur)`, in `examples/anunnaki_board.py`): the real cuneiform sign for « sky » and for a god, pressed as four crossing wedges, each a triangular head and a tapering tail, never a drawn star; with the god's name written beside it (« An ») the first time, small in an empty sky later (« un astre de Marduk »). The prompts leave the space empty: « leave the sky above … completely empty: the sun will be added there later », and « never draw the sun ».

**The pen's scratch is 8 dB quieter** than in the traite engine (`_norm(..., 0.22 * 10 ** (-8 / 20))`): « the drawing sound is too loud ».

**Felt-tip marker colouring, laid in code** (`himiko_marker.py`). The user's brief: broad chisel-tip strokes, visible parallel nib streaks, overlapping strokes and uneven coverage, colouring outside the lines, black outlines kept, « as though a real person coloured a printed colouring-book illustration ». They asked for it to be done in code rather than by re-generating each image in ChatGPT, which also keeps the colour aligned with the pen's lines.
- **Colours are chosen per drawing by looking at it**: render the drawing with a 0.05 grid (`examples/himiko_marker_tools.py grid`), then write `SEEDS[code] = [(fx, fy, ink), ...]`, one or more points per part (robe, skin, hair, mirror, thatch…). A watershed over the ink spreads each seed to the black lines (`_regions`). `'none'` leaves a region as bare paper (the bare hill, the shamans' white ritual robes, the empty corners of a close-up). Check the region map (`himiko_marker_tools.py regions`: every region in its ink, seeds as red dots) whenever colour leaks; leaks come from a seed missing in a region, or a seed on the wrong side of a line.
- **One marker set for the whole film** (`INKS`): earthy for the period (hemp, linen, skin, hair, indigo, straw, wood, ochre, bronze, pine, moss, stone, sea…) and **no red**, so the red motif stays the only red. Keep the same colours for the same people across acts (Himiko: hemp robe and indigo sash; her brother and the official: indigo; the Chinese: ochre-gold, so the outsiders read at a glance).
- **Strokes**: per colour, one hand angle (22–48°), parallel bands across the region at irregular spacing (0.58–0.86 of the width), back and forth; each overshoots its region by 2–8 px, sometimes 12–26 px; rounded-square nib ends, a blot where the nib lands, drier at the lift, darker where strokes overlap (density adds in optical-density space), fibre streaks along the stroke. **Width: the user chose C, 48 px at scale 1** (`WIDTH`) from four widths shown side by side on one drawing; before an act, send `himiko_marker_tools.py sheet` (every drawing fully coloured) (A 24, B 36, C 48, D 64).
- **One thing, one colour.** « You're using many colours for one thing, like the rock and the tree. » A broad stroke crossing a narrow region spilled into its neighbours; every stroke is now clipped to its own region (grown 5 px, softened) or the bare paper, so overspill goes onto the paper only, never into another colour. Give every part of an object the same ink, put a seed in every enclosed part (a sleeve, a shaded side of a rock), and re-seed a drawing whenever its image is replaced (G41's seeds still pointed at the old palace).
- **Nothing left uncoloured, and no element in another's colour.** « Some objects and characters are not finished colouring », then « sometimes you confuse two elements and colour the second with the first one's colour. » Filling every unseeded part with its nearest colour fixed the first and caused the second (stairs painted like the people on them, smoke like the fire, a white under-robe like the ochre over it, the land like the huts). Now only thin gaps (≤ `FILL_GAP`, 9 px: along a line, between hatching) take the neighbouring colour; **every figure, object and surface gets its own seed**, or a `'none'` seed to stay bare paper (water, open ground, smoke, the sky, a gap between figures). Before every render, run `himiko_marker_tools.py audit` on the act's drawings: any part striped magenta has no seed; seed it and run the audit again until no figure is striped. Show the user a `compare` sheet (before / after) for colour fixes, not a render.
- **Light markers only.** « Don't use colours that could cover the drawing lines, like the blue one. » Every ink is lightened toward the paper until its luminance is at least 188 (`LIGHT_MIN`, `VOX_MARKER_LIGHT`; indigo becomes a pale grey-blue), and overlaps are capped 14 below that, so the black lines, faces and hatching always read through the colour.
- **The nib follows the size of the thing.** « Change the size of the brush depending on the size of the object or character. » Each colour is split into parts along the bold contours (hatching ignored, `binary_opening` of the ink), every pixel goes to its nearest part, and each part gets a nib of 0.75 × its thickness (92nd percentile of the distance transform × 2), between 0.3 × `WIDTH` and `WIDTH`: the broad chisel on a robe or a hill, a fine tip on a child, a face or a hand; overspill scales with it.
- **Animation**: after the pen has drawn the lines, the marker colours the drawing stroke by stroke in about 2.2 s, one marker at a time, under the lines, the words and the motif (`MK.colour(entry, dur)` inserts the extra first). Each ~0.25 s of strokes plays the felt-tip `marker` squeak (`fn.scratches`, read by `board.scene`). Shorten `dur` when the camera leaves early.
- **Colour faults the audit does not catch** (*Les Anunnaki*: « Something are not properly colored »): look at every coloured drawing at full size before the render. A limb split between two regions (legs half skin, half kilt) needs a seed in each piece; a pale ink on a busy texture (a fleece kilt) disappears, so darken that ink one step; water cut by a boat or a bank takes a seed on each side; the sky behind a city is `'none'`, with one seed per gap between the buildings; white-plastered houses still take the mud-brick ink; an animal on a field gets its own seed (grey donkeys), or it takes the field's colour. Scenes whose ground runs to the picture's edge (a city, a dig) use `EDGE_GAP[code] = 'frame'` too, otherwise the ground against the edge stays bare.
- **The user's own coloured drawings** (*Les Anunnaki*: « How about if I color the images? »). Put each coloured image in `assets/colour/CODE.png`; `tools/colour_import.py CODE…` (in `videos/anunnaki/`) writes the line drawing the pen draws (`assets/CODE.png`, the dark pixels of the coloured image; the ink-only originals go to `assets/ink/`), and `marker.py` reads the colours back from the same image (`_from_colour`), so lines and colour always line up. The parts between the lines are found and grouped, the strokes are laid per part as usual, and the colour under the nib is the user's own colour point by point (shading smoothed, lightened to `LIGHT_MIN`), so a beige tablet in an orange hand stays beige. Saturated reds become the pottery ink (red is the motif's). **The overspill past the lines takes its own part's colour**, never the colour of the nearest pixel: the grey at a line's edge made a dark haze around every figure, which the user read as black outlines (« use the colour inside the outlines… like colouring continues outside the outlines »). Show a sheet (`marker_tools.py sheet`) before rendering.
- **Coloured images straight from ChatGPT** (the user's choice from *Les Anunnaki* act 2 on: « Give me the prompts to generate colored images directly »). One prompt per drawing, the coloured G01 attached, starting with this style block (in `references/prompts.md`, « Direct colour prompts »): « hand-drawn ink sketch with bold uneven black contour lines and quick hatching strokes, coloured with flat, light, warm colours like a colouring book. No gradients, no heavy shading, no black areas, no red. No letters or numbers anywhere. » Name the colours of the main parts in each prompt (robes, crowns, clay, water), so the film keeps one palette; keep every space the motif needs « completely empty and white: no sky, no stars, no sun », and keep night scenes on white (no night sky). The import is the same as above (`assets/colour/`, `colour_import.py`).
- **Check every generated image against the period before building with it**, and give the user a one-line fix for each fault (« Same picture. … Change nothing else. »), plus a full prompt with the fix written in if the follow-up fails. Faults found on *Les Anunnaki*: a Star of David (two triangles) in place of the rayed star of the seal VA 243; a winged, four-clawed European dragon in place of the wingless mushhushshu (lion forelegs, eagle hind legs, scorpion tail). Build the act with the faulty image meanwhile and swap it when the fix arrives: the import and the layout do not change.
- **Shapes cut by the picture's edge**: the region step pads the array before any morphology (scipy's erosion eats the array border) and closes shapes along the ink's bounding box where ink reaches it (`gap` 41 px). A close-up cut on every side (the hook) uses `EDGE_GAP[code] = 'frame'` with `'none'` seeds in its empty corners.
- **Switch**: `VOX_MARKER=0` renders the ink-only film. **Code-drawn maps are coloured too** (the user, *Les Anunnaki*: « The maps need to be colored too »): seed them like a drawing, one light ink per zone (the land the story is about in a green or the accent's neighbour, the rest pale linen, the sea water-blue), so the zone the narration names stands out; an inset frame closes the regions, and the overspill past the frame is part of the hand-coloured look. Every act that shows an earlier act's drawings (an act opening on the previous act's last view) is re-rendered when the colours change.

**Ink-splatter colouring, the alternative to the marker** (`examples/anunnaki_splat.py`, as `splat.py` next to `marker.py`; *Les Anunnaki*, the user's reference « Some Ink Splatters »: black ink spreading on white, eight takes). After the pen has drawn the lines, the drawing's colours flood in the way the ink moves in the user's footage. The user rejected procedurally invented behaviours (ten « ink explosion, watercolour bleed, wash… » effects made from noise): « go back to the video I send you and try to build and match every behavior in that video ». **The behaviours are the footage's takes, one take per behaviour, never invented.**
- **The footage**: put the clip in `assets/splat/ink_splatters.mp4` and keep it out of git (`assets/splat/` in the project's `.gitignore`: stock footage in a public repo is redistribution). Its ink coverage is read once at 320×180 into `out/_splat_mattes.npy`. Find the takes from the coverage per frame (a take starts where it drops to about 0; cuts show as a jump in the mean frame difference) and look at a contact sheet of the whole clip (one frame a second, `tile=8x5`) to name each take's motion. « Some Ink Splatters » (`TAKES`, `NAMES`, `TITLES`): 1 creep (a feathery bloom creeping upward), 2 star (a spiky starburst), 3 spatter (a splat with droplets flung round it, runs dripping below), 4 flood (a soft dark wave that fills almost at once), 5 corner (a splash washing up from the lower-left corner), 6 diagonal (a diagonal throw with shards), 7 comet (a wide bloom with a trail), 8 rise (translucent fingers rising from the bottom edge).
- **One take per drawing, played as its colour mask**, frame by frame: `info(k)` trims the take to its active frames (from the first moving ink to 97 % of its final coverage; filler frames at the end are dropped) and crops it to its main splat (the largest blob of the last active frame, +6 %; flung drops beyond it would only land on paper, where no colour shows). The crop is stretched over the box of the drawing's colour, at most 1.4 : 1, covering it; a drawing much wider than the take gets two or three copies side by side, staggered by 0.1. Edge takes keep their origin on the drawing's edge (`ANCHOR`: creep and rise at the bottom, corner at the lower left) and are not mirrored (`NOFLIP`); the others may be. The footage's grey is kept (matte / 210), so the soft takes stay soft. The take plays over the first 72 % (`PLAY`).
- **The colour** is the marker's: for a drawing with the user's colour image, `marker._from_colour` (lightened so the lines read), limited to the coloured parts grown 10 px; **for a code-seeded map, the marker's finished colouring** (`MK.Colouring(...).layer(1.0)`, its stripes kept), so maps get a take too. Under the lines and the words. While the ink spreads its rim is a little darker (pigment pushed to the edge), gone by the end; the last 14 % soaks any grey left to full colour, so the final state is the clean colouring.
- **Pace** (the user: « the splats speed is rushed at the end »): from 30 % of the time (`SPREAD`) the ink also spreads past the take's last ink, along a front ranked by distance (plus smoothed noise) so its coverage grows evenly; the front is a Hermite curve that starts at the pace the take had (slope `m0`, measured as coverage per unit of time before `SPREAD`) and eases to zero in the last corners. Check the coverage curve (`mask(p)` over the coloured parts, 11 steps) for every take on a drawing: no step above about 0.2 except a flood's first. 3.5 s per drawing (`colour(entry, take, dur=3.5)`).
- **Use**: `splat.colour(entry, take=k)` in place of `MK.colour(entry)`; in *Les Anunnaki* act 1 every drawing, map included, takes the eight in turn in order of appearance (`take=1 + i % 8`), so a short act shows them all. Silent (`fn.scratches` returns nothing; `fn.sound` only carries the timing).
- **Samples first**: a reel of every take on one drawing, the original take playing in an inset (`examples/anunnaki_splat_demo.py CODE out/splat_demo.mp4`, 4.5 s each, labelled), then the full act, before using it in a film.

**Blue watercolour drawing style** (*Les Anunnaki*, the user's reference: a quill and an inkwell, loose thin dark-blue ink lines over soft transparent blue washes, white paper showing, a fine sparkly grain). When the user brings a new drawing style, ask what they want from it (the look of the colour only, the pen, a drawing in the film) and the palette; « I want the drawing style » means **new drawings**, not a recolouring of the old ones: a code restyle of dense engravings (`examples/anunnaki_aquarelle.py`, `wash()`: one blue pigment by value, blotches, pooled rims, dry-brush streaks, granulation) still reads as a blue engraving and was only a first sample.
- **Prompts** (`PROMPTS_AQUARELLE.md` in the project): every prompt attaches two images, the style reference (the user's picture for G01, then the approved new G01) and the film's current drawing of the same code, and says « redraw the second image in this style: keep its composition… with fewer, lighter lines », so the camera moves and the timing still fit. One full style block repeated in every prompt (loose dark-blue sketch lines, almost no hatching, transparent washes from pale sky blue to deep indigo, pooled edges, white highlights, granulation, one blue only, no black, no red, no letters), then the scene. Give every prompt written out in full (the user asked « give the full prompt »), G01 alone first. **Ask for the old drawing's aspect** (the user's G01 came back square where the old one was 3 : 2, and the act's opening camera cut the top off).
- **Import** (`examples/anunnaki_aquarelle_import.py`, as `tools/aquarelle_import.py`): the paintings go in `assets/aquarelle/src/CODE.png`; it writes the pen's lines (`assets/aquarelle/CODE.png`, black on white) and the wash (`assets/aquarelle/colour/CODE.png`). A line is a stroke darker than the paint around it: a black-hat (round closing, radius 4 px, of the lightly blurred luminance, minus it) above 24, plus anything near-black; blobs under 40 px are grain, not lines. A broad deep wash (a canal, a shadow) stays paint. The wash fills each line with the average of the paint around it (a normalised Gaussian that leaves the lines out), never a grey closing (square blocks). Check both halves side by side before rendering.
- **In the film**: `VOX_LOOK=aquarelle` switches it on, drawing by drawing: a code with `assets/aquarelle/CODE.png` takes those lines (`plates.Drawing`, its pen-order cache key gets `_aq`: the old drawing has the same size and would lend its order), drawn in the blue line ink (`aquarelle.lines`, `LINE = (34, 70, 112)`); its colour is the user's own wash, not the marker's (`aquarelle.painted`: the wash as a layer that multiplies onto the parchment, white staying clear), revealed by the footage's ink takes (`splat.py`). Codes without a painting keep the old look, so an act can switch drawing by drawing. Sample the act's opening (the first three drawings, 18 s) before asking for the rest.

**Prompts must explain the sentence, not decorate it.** The user rejected four drawings that only illustrated a word: a jar and a bell for « Les Yayoi n'avaient pas de système d'écriture » (replaced by a Chinese scribe writing beside a Yayoi elder telling a story aloud), a balance for « le pouvoir suprême » (the queen seated above her bowing brother), three villages with tiny shamans on towers for « chacun des royaumes soumis à Yamatai avait à sa tête un chaman » (each shaman large, leading their own people, all bowing toward Yamatai's palace on a hill). Before giving any prompt, read its exact sentence and check that the drawing shows every part of the claim (who, doing what, under whom), with the figures large enough to read, and the period's clothes and objects.

**Performance**: the sound-effects ducking pass used `np.convolve` with a 0.25 s box (12 000 taps) on a minute of 48 kHz audio and stalled four parallel renders for over an hour; `sfx._box` is a running-sum filter with the same output. If a render shows no `frame` line after a few minutes, look at where it is (`py-spy dump --pid`) before waiting longer.

### 22. No pen: the watercolour soak-in (*Les Aïnous*)

Built on *Les Aïnous* (French, 127 story clips, 18 min, Dec 2026, `videos/ainu/`), from the user's notes on act 1. Use it when the user says « don't use drawing effect » or wants the paintings to arrive whole. Model act: `examples/ainu_act1.py`; engine `examples/ainu_soak.py` (as `soak.py`), plus the board engine of section 21 with one change in `board.py` (an Entry with `nopen` skips the pen's lines and its scratch).
- **The painting soaks in as a whole**, lines and washes together, the way wet paint spreads: `soak.soak(entry, dur=2.2–3.2)`. A wet front starts at two or three points in the picture's heaviest pigment and spreads with feathered, uneven edges, a little darker at the moving edge. **Sharp from the first frame**: a first version started blurred and pale (« still wet ») and dried sharp, and the user rejected it: « The splatter is blurry in the beginning ».
- **Words** are now written with a dip pen, letter after letter (`soak.nib`, `examples/samurai_soak.py`; on *Samouraïs* the user asked « make the text written with ink nib »). On *Les Aïnous* they first soaked in like the paintings (`soak.write`, the same call as `board.write`, silent): « Give the text the same effect as images ». Each word still appears on its spoken word. The map's dashed route is still drawn progressively (a line advancing is its meaning).
- **Images as full screen as possible**: the camera at rest frames each painting so it fills the frame's height (`ZF = 1080 / 880`, divided by the painting's scale), then the slow push or pan. **Words go inside the painting's own white space** (`frac='box'`), never under or over it, where a full-frame painting would push them off screen; ask for that white space in the prompts.
- **Keep each painting whole while the camera rests on it**: `KEYS = fit(KEYS, scales=...)` (`examples/ainu_ta.py`) cuts the reach of every push and pan so the painting it rests on stays across the frame and covers it top to bottom (« some scenes that move slowly go too much out of the frame »). Run `tools/frame_fit.py N` (0 overshoots) before every render.
- **The camera is Himiko act 1's, copied literally, in every act** (rule 58, `examples/ainu_himiko_spread.py`, `examples/ainu_plan_act11.py`), steps and sizes ×1.1 together; the plan map draws both at one board scale so the sizes compare 1:1.
- **Maps are painted in code in the film's watercolour** (`examples/ainu_make_maps.py`): pale wash on land, the place the story is about in a deeper blue, coasts in the line ink, rounded (Chaikin) so the 1:110m outlines read as drawn, and land cut by the picture's edge fading out like a wash running dry. They soak in like the paintings.
- The ink footage of section 21 (`assets/splat/`) is not in git: when it is missing in a new session, the soak-in needs nothing from it.

### 23. Long films in the watercolour style (*Samouraïs*)

Built on *Samouraïs* (French, 315 clips, 31 acts, about 420 paintings, 42:48, Dec 2026, `videos/samurai/`): section 22's style, carried over 40 minutes. Model act `examples/samurai_act29.py`; engine `examples/samurai_board.py` (as `board.py`; the ground and the paintings are drawn faster than in the Aïnous version, with the same picture) and `examples/samurai_soak.py` (as `soak.py`). **Start a new film of this kind from the `oni_*` files of section 25, which continue these; the Samouraïs files remain the reference for long films.**

**Order of work.** Storyboard the whole film into chapters and acts first (table: code, clip, painting, words). Then 2–3 acts at a time: prompts, the user's images, import, build, contact sheet, draft, approval. Nothing is rendered at full quality until every act is approved.

**Narration, for every act, unasked** (the user: « Always do that »).
- `check_clips.py FIRST LAST` after aligning. It lists clips whose last words were not heard, whose sound is cut at the end, and words heard differently. Listen to what it flags: the speech recogniser misspells foreign names, so a « heard differently » line proves nothing by itself; the names go into `names_reel.py` for the user to hear (section 26).
- Give the clips to re-record as text in one block, **no clip numbers, a blank line between clips**. Gain-match each new recording to the one it replaces, and align it again: an act's cues are looked up by word, so a changed text can break them.
- A line that history contradicts stays off screen and is reported to the user, who may re-record it. Keep the list in `STORYBOARD.md` (« Claims »).

**Words on screen: places, dates and names, nothing else** (the user: « use minimum text »). An act may have none. The chapter cards' titles are the exception.
- **Spell names for the eye, not the voice.** The script may be spelled for the narrator (« Ouésougui Kènchine »); the screen says « Uesugi Kenshin ». The cues keep the script's spelling. Write the table of names before act 1 and have it read. On *Samouraïs* this was seen when 30 of 31 acts were rendered: 17 had to be rendered again.
- Great Vibes makes Roman numerals unreadable: « 12e siècle », not « XIIe ».
- Each word stays whole in the frame until the camera leaves, clear of faces; check with `check_words.py`.

**The paintings must not touch** (the user: « too much interference between scenes », « need to not be attached to the previous scene »). Himiko act 1's spread still decides the path (rule 58). `examples/samurai_separate.py` then lengthens only the steps that are too short, until no neighbour shows while the camera rests. Fading the neighbours out was tried and refused.

**Images.** Section 22's rules, plus the seven steps in `references/prompts.md`.
- ChatGPT's recurring faults here: family crests on the wrong clan, fake letters on armour and fans, European battlements, patches of grey, brown or pink (`examples/samurai_one_blue.py` repaints them), a famous helmet crest drawn beside the head. **When it repeats a mistake twice, stop describing the object and change the viewpoint** (Date Masamune's crescent was only right once he faced the viewer).
- A refused prompt is reworded around the threat or the aftermath, never the blow.
- The user sends images in order, sometimes without names: match each one to its prompt by looking at it, and say when one is missing or sent twice.

**Chapter cards.** Each chapter opens on a card (one painting, its title, about 7 s, no voice) at the end of the act before it. Each card has its own music cue that suits its subject (shakuhachi and night insects for the ninjas, a volley for the firearms). Bring all cues to one loudness and check that they still work above 250 Hz, which is all a phone plays (`examples/samurai_card_check.py`).

**Music: an original score in code** (`examples/samurai_music_score.py` instruments and cards, `examples/samurai_film_score.py` the whole film). One mood for each act, or for each turn inside an act; two stems, the bed and the cards. The approved level: the bed about 15–17 dB under the voice, dipping a little more while it speaks. Send one act with its music and get the level approved **before** the final mix.

**The final** (`long_film.py`, measured on 4 cores):
1. `check_words.py` on the drafts, and one read-through of every act's sheet. A spelling fixed now costs a minute; after the render it costs hours.
2. `long_film.py render` in the background. It takes several hours for 40 minutes of film. Finished acts are kept, so run it again after any stop. A background waiter ends after 2 h: check that the render is still going and start another waiter. The act that follows a corrected act must be redone too when it opens on that act's last picture.
3. `check_words.py` again on the finished acts. Look at every sheet.
4. The score from the finished acts' real lengths, then `long_film.py mix bed.wav cards.wav`. Joining 31 acts without its `aresample` step let the voice drift by more than 0.1 s.
5. `long_film.py check`: a steady offset (about 26 ms) is fine, a growing one is not; loudness −17 to −15 LUFS. It measures the sound file that `mix` saves beside the film; reading the 15 GB film itself for that took over 10 minutes.
6. **Disk:** a 43-minute film at CRF 12 is 15.5 GB and its acts as much again: about 32 GB free. Delete your own superseded renders first.
7. The page (`examples/samurai_youtube_page.py`) after the last render, so the chapters use the real lengths. `long_film.py copy 1450` makes a viewing copy (about 30 minutes) for the user's Drive.

**The machine can be cleared.** `out/` is not in git. Commit everything else after every change, and tell the user that the finished film exists only here until it is uploaded.

### 24. Uploading to the user's YouTube channel

The film goes from this machine (about 20 MB/s: 15.5 GB in 14 minutes), so the user's slow connection does not matter. **Always private.** The user decides when it goes public.

**Way 1: the user's own Google app (worked on *Samouraïs*; since December 2026 try way 2 first, it asks nothing of the user).** It has 100 uploads a day of its own and, by Google's rules read in December 2026, needs no review for that. YouTube's help page still speaks of videos locked as private, so test a new app first.
1. The user creates the app once (steps below), then makes a fresh access token for each upload in the OAuth Playground.
2. Ask for the token with `request_credential`, host **`youtube.googleapis.com`**, type bearer. **Never in the chat**, and no screenshot of the Playground. `401 invalid_token` means the wrong or a partial value was pasted: the right one starts with `ya29.` (not `1//`, `GOCSPX-` or `4/`). To tell a bad token from a bad copy, have the user send the `channels?part=snippet&mine=true` request in the Playground's Step 3.
3. `youtube_upload.py channel`: if it is not the user's channel, stop and ask.
4. First use of an app: upload a 10 s test (`--test`). The user sets it to « Non répertoriée » in Studio. If it changes, the app is not locked.
5. `youtube_upload.py upload FILM.mp4 YOUTUBE.md CHANNEL_ID`, in the background, then `finish VIDEO_ID --thumb thumbnail.jpg --at DATE` before the token's hour ends (or `open` it before the render is done, section 28). A date is set only when the user has agreed to it, in UTC (4 p.m. in Paris is 15:00Z in winter).
6. Check `status` once more a few hours later: processed, the full length, HD. If the token has expired, read it through the user's Composio connection.

**The app, in the user's language** (French labels, December 2026): console.cloud.google.com → Nouveau projet → activer **YouTube Data API v3** → **Google Auth Platform** → Commencer, cible **Externe** → Audience: add their own address as **utilisateur test** → Clients → Créer un client, **Application Web**, URI de redirection autorisé `https://developers.google.com/oauthplayground`. Then developers.google.com/oauthplayground → gear → « Use your own OAuth credentials » → scope `https://www.googleapis.com/auth/youtube` → Authorize APIs → choose the channel → Exchange authorization code for tokens.

**Reading and answering comments** uses the same app, but the scope is `https://www.googleapis.com/auth/youtube.force-ssl` (it covers comments; ask for it from the start). `quotaExceeded` on a fresh token of an app that was hardly used: the token may come from the Playground's own shared app, because its settings are lost when the page is reloaded; have the user tick « Use your own OAuth credentials » again and make another. `invalid_grant`: the one-time code expired or was exchanged twice; Authorize again. A lost client secret cannot be shown again: add a new one under Clients.

**Way 2: the user's Composio connection.** Open the resumable session with `COMPOSIO_PROXY_EXECUTE` (POST `https://www.googleapis.com/upload/youtube/v3/videos`, `uploadType=resumable`), save its `location` address outside the project and run `resumable_upload.py`. The daily limit is **shared by all of Composio's users** and is often used up by the afternoon; it resets at midnight Pacific time (08:00 UTC in winter). At 10:14 UTC it worked at once, with no token to make: the steps are in section 30. Google Drive works the same way (`/upload/drive/v3/files`) with no such limit; check the free space first.

**Never upload twice.** If an upload is scheduled for later and the film goes up another way, delete the scheduled task at once. Session addresses are secrets: never committed, deleted after use.

**The page and the launch.**
- The title is the user's, used exactly. Thumbnail: the user's image exactly as sent; if it resembles a known game or film, say so once, then keep that name out of the title, description and tags.
- The description: what the film answers, chapters, sources, « Pour aller plus loin », one line saying plainly that the pictures are made with AI and the music is original (section 26).
- What is left for the user in Studio: the end-screen « S'abonner » element on the logo circle, the Restrictions column, the « Contenu modifié » answer (their declaration), deleting the test video.
- Publish when the viewers are free, not the moment the upload ends: the time that counts is when it goes public. Their own « Quand vos spectateurs sont sur YouTube » beats any general advice; say what is a guess.

### 25. Living paintings: the picture changes as it is said (*Les oni*)

Built on *Les oni* (French, 41 clips, 55 paintings, Dec 2026, `videos/oni/`), in the style of sections 22–23. The user, on the scene where the shadow behind a written word turns from a ghost into an ogre: « Make sure you use this kind of animation you did whenever it's good to … and make sure you follow in the upcoming videos what we did here. » **For a new watercolour film, start from the `examples/oni_*.py` files** (`oni_act2.py` is the model act; `oni_board.py`, `oni_soak.py`, `oni_brushfont.py` are the engine) and follow this section.

**First, what is the sentence about?** Before a prompt, name the sentence's subject in one word: a text, a word, a place, a person, an object, an event, a change, a creature. That subject is the largest thing in the picture. On act 2 the narrator spent four clips on a *word* (its character, the old texts that use it, its meaning getting narrower), and the first prompts drew one monster after another. The user: « it's just generating drawing of monsters. Doesn't look right, just always about the drawing. » What was approved instead:

| The sentence says | Refused | Approved |
|---|---|---|
| the word is written with a character from China that means « ghost » | a ghost rising from an ink stain | a master's great sheet of paper, the character written on it, the ghost only a pale shadow behind the paper |
| the character is found in Buddhist texts | monsters climbing out of a scroll | the scroll from above, its real text writing itself, the one character turning dark |
| the word's meaning narrowed to the ogre | a scholar showing drawings of monsters; then a cabinet with a labelled drawer for each spirit (« I still don't think this is a good idea ») | the same sheet comes back, and the shadow behind the same word becomes the ogre's |

Read each run of sentences together: when several are about one thing, that thing is the thread, seen again each time and changed each time.

**When an idea is refused twice, stop making prompts.** Ask the user to choose between two or three concrete ideas, each in two plain sentences, one recommended (plus « something else is wrong »). A chosen idea was approved at the first image.

**The animations to reach for.** One idea for each animated scene, and only where the sentence itself says that something is written, named, found, revealed or changed. The other paintings simply soak in; two to four living paintings in an act of sixteen is right.
- **A word written inside the scene**, on paper that belongs to the picture (a sheet, a scroll, a label, a sign), in the real order of its strokes, on its spoken word: `write('鬼', 300, fx, fy, at, dur=1.1, frac='box')`; stroke paths in `oni_brushfont.py` (`STROKES`, `kanji_clock`).
- **A real text that writes itself**, column by column in its own reading direction, pale, then the one word that matters turns to the film's dark ink: `oni_sutra.py`.
- **One state that turns into another** (a shadow, a face, a season, a map, a building and its ruin): `scripts/living.py`, `turn(before, after, box, at, dur)`. The new state grows out of the old one like wet paint. It starts on the word that announces the change and is complete just before the word that names the result.
- **A scene that comes back changed**, so the viewer compares by themselves: same object, same frame, one difference. `living.set_in()` puts the first scene's paper into the second painting, so the change starts from exactly what was seen before.

**More of them, made on act 3** (`examples/oni_act3.py`, `examples/oni_fix_act3.py`):
- **A colour that arrives with a name**: the first state is the same painting with that one colour turned back to the film's blue (`g25`: a ramp of the painting's own blues, read by lightness), then `turn(..., seeds=[the face])`.
- **An object that becomes skin, a man who becomes a giant**: `turn(..., seeds=[...])` grows from the points you give (the edge of the mask, the man's place).
- **Lights that come on one by one**: `living.lights(before, after, points, at, gap)`; the painting is made with every light on and `g41` puts them out.
- **Something that comes last** (a hand out of the trees, smoke from a bowl): the first state is the painting with that thing painted out (`g37`, `g38`), so no second image is needed.
- **Something to follow in the picture** (a scroll across the floor, footprints up a mountain): the paint follows it, not the camera: start the soak at its near end. (Arriving close and widening was built, then rejected with every other zoom, section 27.)
- **Two images that should match:** measure it before building (SIFT and an affine fit: within 2 px, use them as they are). When the second came back at another size, take only what changes (the shadow) from it and set it on the first one's wall (`g34`); do not send the user back to ChatGPT for it.
- A change never starts before its painting has finished soaking in: print both times and compare.

**And on act 4** (`examples/oni_act4.py`, `examples/oni_fix_act4.py`):
- **A thing that leaves its picture and becomes another** (a terrible face on a wall shrinks and becomes a roof tile): `living.become(...)`. ChatGPT rarely keeps « the same place, the same size » between two images: do not ask for it again, cut the thing out of both (`g53`, `g54`) and let it travel while the frame stays still. The old figure and the new one stand at the same spot, so nothing reads as a zoom.
- **Lights that go out**: `living.lights` with the lit painting first. **A night that closes in**: `turn` with seeds all along the picture's edge, the torch last (`g52`: the same painting put on a darker scale of the film's blues; multiplying it turned violet or grey).
- **Eyes that open**: two images; take only the eyes from the second (`g50`).
- **To paint something out**: `membrane` for the tone, `tiles` (spot noise) for plain paint grain, `quilt` for foliage, from the film's own paintings. Mirrored tiles show a pattern.
- **Check each new image for** a warm tint on lit paper (`blue`), a companion dressed differently from the others, a modern tool.
- **The intro and the ending keep the calm camera too:** `"intro": {"push": 0}` in episode.json's brand block; the outro (`examples/oni_act5_outro.py`) has no close-up on the bell, the three icons fit one still frame.
- **The score** (`examples/oni_film_score.py`): one mood for each turn of the story, set on a clip or on a word; at the sword stroke the drums stop dead and one blow is left. The bed 16 dB under the voice, ducking ratio 2 (3 made it swell in every pause). With the intro, five acts and the ending drawn, send one 720p preview of the whole film with its music: everything is approved at once.
- **Read every word the font draws** before rendering: the Gingsul demo's R and k read « Th » and « p »; `brushfont.py` builds them from its P, A and k.

**Always give the ideas first** (the user: « always give idea how we could make the scene or animate the scene »). Before the prompts of an act, send a table with one line for each scene: what we see, and how it is made or animated (what changes, on which spoken word; or how it soaks in and where the camera pushes, when plain is best). Mark the few living paintings recommended and say how many images they add. The prompts follow the ideas the user keeps.

**Prompts for a living painting.**
- The surface that will change or be written on is asked for blank, « seen exactly from the front (or from directly above), without any perspective », edges straight and parallel, with its size in the picture, and « it is written later ». Real letters are never asked from ChatGPT.
- The second state is a new full prompt with the finished first painting attached: « the same … in the same … as in the second attached image: same shape, same size », then the one difference, described exactly.
- Every prompt ends with: « On the left and right sides, all the lines and washes stop before the edge of the picture, in an uneven, ragged border: nothing is cut off by the sides. » (Two paintings had come back with an arm or a rock cut straight by the edge.)
- Always the full prompt, ready to copy, in the chat, even for one change, with what to attach and in which order, and two or three things to check when it comes back.

**Writing real text on screen.**
- Copy it from a published edition, find the passage again in that edition by program, and give the source to the user. Say what was adapted (seven characters in a column instead of seventeen, so it reads on a phone).
- Anything the painting shows in front of the paper (a head, a hand, a stick) hides the writing: mask it.
- It belongs to the object, so it does not break « places, dates and names only »; free-standing words still follow that rule.

**The lettering: Gingsul, for every film** (« Use this font from now on », then « Add the font to the skill »). `scripts/brushfont.py` holds all of it; use it in place of the older `examples/oni_brushfont.py`.
- **Once in each new session:** ask the user for `gingsul-demo.zip`, then `python3 scripts/brushfont.py install gingsul-demo.zip`. It goes to `assets/fonts/private/`, which git ignores: the licence is personal use only and this repository is public. Never commit it. Its Read Me names YouTubers among those who must buy the licence: say so once before a monetised upload.
- **Before any word goes into a film:** `python3 scripts/brushfont.py sheet out.png "Aterui" "789"` and read the picture. Then `brushfont.mask('Honshū', 200)` gives the ink mask.
- **What the demo lacks is made from its own strokes:** A (crossbar), R, K and k, the small n without its bar, hyphen, apostrophe, é, circumflex, and the macron of Japanese names (ō, ū). **Dates** use the digits of Protest Revolution (free, OFL, `BrushDigits-subset.ttf`), the closest dry brush of twelve compared. Any other sign raises an error instead of printing the demo's stamp.
- Other scripts use a free brush font cut down to the characters needed, with its OFL text beside it.

**Camera.** Rule 58 still holds. When the slow push would cut heads or horns at the top of a painting, let the push lean up (`y - 440 * scale`, held by `fit`), except where the subject is low in the picture. A painting shown for less than about 4.8 s soaks in 1.4 s instead of 2.2.

**Building and checking.**
1. Look at every image when it arrives, at full size, and give a verdict for each: approved, repaired in code (an extra mole, a cut edge; keep the `.orig.png`), or a new full prompt. Correct a costume or an object that reads as modern (a judge's flat cap that looked like a graduation cap).
2. Look at a living painting before, during and after its change, one still at full size for each: this is where the stray marks show (the tip of the first scene's brush, the second state's elbow outside the box).
3. `draft_parts.py N 4` renders the act in four parts at once (80 s of film in about 3 minutes on 4 cores), then: every clip at its place in the sound, words on time, no jump where the parts join, one contact sheet.
4. Send the draft with a short table of what is new and the exact times to look at, and wait for the approval of the act.

### 26. What the viewers said (comments on *Les Aïnous*, December 2026)

The user: « Use those feedbacks from the comments to update the skill and make sure to follow them in the future. » 23 comments were read; these are the points that came back, and what every new film does about them.

**1. Names said right, before anything is built.** The heaviest complaint: « Jômon » and « Honshû » said wrong (« ça vous décrédibilise »), and « Jésus-Christ » said « crite », where one viewer stopped at 2:25.
- When the clips arrive, write `pronounce.json` in the project (each name: how it is spelled on screen, how it should sound) and run `names_reel.py`: every name of the film, one after the other, in one short sound file. Send it to the user with its table and ask which ones are wrong. Claude cannot judge a pronunciation by itself: say so, never report a name as well pronounced.
- Give the clips to re-record in one block, with the name respelled for the ear (« Djô-mon-n », « Hon-chou », « Jésus-Kri »), before the first act. A name corrected after the acts are built moves every cue behind it.
- Look up how a foreign name is really said (long vowels, final « e » of Japanese and Ainu = « é ») before writing the respelling. In dates, « avant notre ère » avoids the word that voices get wrong.
- `check_clips.py`'s « heard differently » lines are harmless for common words only; every line on a name goes into the reel.

**2. Honest about AI.** Several viewers used « vidéo IA » as a reproach.
- The description says it plainly: « Illustrations : images créées avec l'IA pour cette vidéo (pas des documents d'époque). » Never « peintures originales » alone.
- Whether the voice is AI is for the user to say: ask once, and never claim that it is or is not.
- What answers the reproach is precision: right names, listed books, no wrong object in a picture.

**3. A title and claims that a specialist cannot contradict.** « Le peuple oublié » was attacked by viewers who know the Ainu from a famous manga.
- Before proposing a title, ask who would answer « c'est faux » and why. Prefer what is surprising and true to what is dramatic and vague.
- Read the script as someone who lives there or studies it: titles and offices at the right date, figures, « first », « only », « forgotten », « primitive ». Give the user the doubtful lines, with the source, **before** the recording when possible, and otherwise before the first act.
- A mistake that stays in a published film is corrected in the description or a pinned comment, with the user's agreement.
- On a disputed subject (who came first, who is indigenous, who is to blame), say what is established, by whom, and that the rest is debated.

**4. Hard customs get their meaning.** The bear ceremony shocked viewers who then judged the whole people. When a film shows a sacrifice, an execution or a cruelty, one sentence and one picture say what it meant to those who did it, without excusing it. Loaded words (« barbares », « primitifs ») are always clearly someone else's words.

**5. Somewhere to go next.** Viewers asked for more to read, and several named the same manga. The description has « Pour aller plus loin »: one or two books (in the film's language when they exist), a museum or place to visit, and the well-known film, manga or game on the subject. Checked, never invented.

**6. Answering comments, only when the user asks.**
- Read everything first, replies and comments held for review included; check that the channel has not answered already. Check every fact before it goes into a reply.
- Worth an answer: a question, a correction, a personal story, a thoughtful message, the most liked comments. Not worth one: insults, long political posts, a plain « merci » (a heart from the user is enough).
- Post friendly and factual replies when the user has asked for replies. **Show first** those that speak for the user: AI, a mistake in the film, a promise, a disputed subject.
- Short, in the viewer's language, no flattery, no adjective that gives the user a gender. Ask something back when the viewer knows the subject.
- A reply must agree with the film's description: if one admits something the other hides, tell the user.
- Afterwards, tell the user what the comments teach about the next film.

### 27. A calm camera (*Les oni*, act 3)

The user, after three acts: « Camera shaking, zooming in and out is too disturbing. » This wins over every push, pull and follow move described in the older sections. Two causes, measured, both fixed in `examples/oni_board.py`, `oni_ta.py`, `oni_himiko_spread.py`:
- **The shake.** `scene()` placed every painting on whole pixels, so a slow move trembled by up to 1 px a frame. The painting is now resized from its exact position (`Image.resize(box=...)` with fractions) and the paper's grain glides between pixels too. Projects that copy an older `board.py` need this change.
- **The zooms.** Himiko's sizes (0.85 to 1.35) made the camera zoom by up to 48 % between two paintings, and each rest had its own push of 3 to 14 %. All paintings now have one size (`SIZES = [1.0] * 10`), and `KEYS = level(KEYS, POS, ZF / SCALE[...], skip=...)` puts every key at one height, on the painting's centre.
- **Still at rest**: shown the same 24 s with a still camera and with a slow level glide (10 px a second, `VOX_GLIDE=10`), the user chose « Still, for the whole film ».
- **Travels** keep their times. Long steps are cut to the shortest that keep neighbours out of the frame (1749 across), so they are slower and all alike, and `Board.blur` adds a half-shutter motion blur, without which a fast slide flickers.
- **When an older act's paintings change size, its words must follow**: a word's size is in board units, so multiply it by new scale / old scale (« Shuten-dôji » came out 35 % too big and touched the frame's edge). Look at every word's frame again.
- **Check**: `python3 scripts/shake.py film.mp4 T0 T1` on each rest (jitter near 0), and print the set of zooms in `KEYS`: it must hold one value.

### 28. Finishing a film: thumbnail, final render, launch (*Les oni*)

Once the preview with its music is approved, everything below runs without another question, except the thumbnail, which the user approves.

**The thumbnail, in the channel's style** (`examples/oni_thumbnail.py`; the user: « similar to the one of the last video »). Look at the last two first: `https://i.ytimg.com/vi/VIDEO_ID/maxresdefault.jpg`, side by side.
- Black ground; one large watercolour face looking at the viewer, on the right, cut by the right edge; white serif capitals on two lines at the left, the second line larger (« LES DÉMONS / DU JAPON »).
- The face comes from the film's own paintings: the largest one seen from the front, on white paper. Cut it by the darkness of the paint for the hair, and by a polygon that follows the inked outline for the body, so no paper is left between the hairs and there is no hole in a shoulder or a horn.
- Its tones are pushed to near-black blue and pure white, as on the others; at its painted contrast it looks grey on black.
- **The figure keeps its own painted edge.** A shoulder faded into the black was refused (« the fade on the shoulder is not good »). Place and scale the figure so that its real outline fits; never hide an edge with a gradient.
- Send two versions that differ by one thing. Here all blue, and the film's red on the face with the eyes, tusks, hair and beard left as they were: the user chose **the red**.
- Letters: Cormorant Garamond Bold (`assets/fonts/`, free licence beside it), 16 % taller and slightly thickened, the closest to the earlier thumbnails. The film's brush font is for the film, not for the thumbnail.
- Look at it at full size, then enlarged on the hair, the horns and the shoulder, then at 300 px beside the last two.

**The final of a short film.** `nproc` first: the machine can change during a session (1 core, then 4). On 4 cores, `long_film.py render --jobs 4` drew 5 min 04 in 15 minutes, while the thumbnail and the page were being made.
- Before restarting a render, stop its acts too: stopping `long_film.py` alone leaves them running, and two processes then write the same act. `long_film.py` now refuses an act that is still being drawn.
- One mood score without chapter cards: `film_score.py bed out/score`, then `long_film.py mix out/score/bed.wav --bed 0.5 --ratio 2`, the level the user approved.
- Compare the final with the approved preview: its sound at ten places (0 ms apart, match above 0.99), its length, no dark frame, one sheet with a picture every 8 s.

**The launch.**
- **Open the upload while the token lives**: `youtube_upload.py open YOUTUBE.md CHANNEL_ID --to URL_FILE --at DATE` (URL_FILE outside the project), even before the render is done; then `resumable_upload.py FILM URL_FILE`, which works after the token's hour. Title, description, tags and date are fixed at the opening, so the page is written first. The thumbnail (`finish VIDEO_ID --thumb`) and `status` still need a living token.
- 438 MB went up in under a minute, and YouTube had it in HD a minute later. Delete URL_FILE, then read the video back: private, the right `publishAt`, full length, HD, thumbnail, number of tags.
- **« 8 pm » is not one time.** Compute the publishing hour for each country that matters, on that date, with `zoneinfo`, and say the city when confirming. Do not write a country's offset from memory: Morocco went back to GMT for good on 20 September 2026 (decree 2.26.530), so 8 pm in Paris is 7 pm there in winter and 6 pm in summer.
- Before a scheduled film goes public, list what is still open (a source's permission, a font's licence) and say that removing the schedule keeps it private.

### 29. Three image styles that uncover the picture: charcoal, woodcut, engraving

Tested in December 2026 on one scene of *Les oni* (a giant and a traveller, 16 s, the user's voice); the user then asked for all three in this skill. References: `examples/prints_charcoal_reference.jpg`, `prints_woodcut_reference.jpg`, `prints_engraving_reference.jpg`. Code: `examples/prints_scene.py` (pictures) and `examples/prints_sound.py` (each craft's noises). **Charcoal has carried a whole film since: section 30, start there.** Woodcut and engraving have not: build one act, show it, and only then the rest.

What the user refused on the way: scenes drawn by code (« Drawing using code is low quality »), cut-out puppets, acting characters. The picture is always a ChatGPT image; code only uncovers it, recolours it and gives it air.

**The prompts.** Follow section 3 and the seven steps of visual thinking; put one of these blocks first, then the scene, then the focal point.
- *Charcoal:* « Wide landscape illustration, 16:9, filling the whole frame. Hand-drawn charcoal and chalk on rough black paper: smudged edges, visible paper grain, broken chalk strokes, large areas left black. Only black, soft grey, cream chalk and a little warm orange chalk. No shine, no photographic detail, no border, no text. » Name the one source of light and say what it touches, strongly, weakly, not at all.
- *Woodcut:* « Wide landscape illustration, 16:9, filling the whole frame. Traditional hand-carved woodcut print: thick black shapes, visible gouge marks, slightly uneven ink, cream paper showing through. Only three colours: black, cream and one flat brick red. No grey, no gradients, no shine, no border, no text. » Change the third colour to suit the film, and keep it for the whole film.
- *Engraving:* « Wide landscape illustration, 16:9, filling the whole frame. Hand-coloured engraving from a 19th-century travel book: clean black engraved lines, simple parallel hatching, pale watercolour tints slightly outside the lines, aged cream paper. Faded red, dull green, pale blue and ochre only. No shine, no photographic detail, no border, no text. » Look at the fine lines at full size: this is where ChatGPT goes wrong.
- **Every picture fills the screen** (section 29's rule, below). End each prompt with: « Compose for a full 16:9 screen: keep every head, horn, hand and key object well inside the picture, with a clear band of plain background, one tenth of the height, along the top and the bottom. »
- ChatGPT kept neither the asked scale (« no taller than the oni's knee » came out at mid-thigh) nor the palette (the charcoal skin was red). Check both.
- When something must appear, disappear or change on a word, ask for a **second image of the same scene** (« use the attached image as the exact reference; change only… »): cleaner than erasing by code.

**Full screen, no margins.** The first test kept the 3:2 pictures whole, on paper with margins at the sides. The user: « Don't you think that the images need to be full screen? » Filling the screen made the same pictures far stronger, even with the feet out of the frame.
- Width 1920, crop only the height. A 3:2 picture loses 16 % of its height: choose what goes with `TOP` in `prints_scene.py` (0 keeps the top, 1 the bottom), and look at every head and hand. Losing feet or ground is fine; losing a horn, a hand or the thing being said is not.
- ChatGPT often answers a 16:9 request with a 3:2 picture: that is why the prompt asks for empty bands. If a picture cannot be cropped, ask for it again, wider, with the first one attached.
- No torn edge, paper frame or black border around it. From one picture to the next, the new one fills the screen too: a level slide edge to edge, or the new picture uncovered over the old one by the style's own craft (light, gouge, ink).

**How each one is uncovered** (`strokes()` makes a map that says when each point is drawn, with strokes that follow the shapes; every part has its own time):
- *Charcoal:* the eyes in the dark, then cold moonlight on the shapes in the order they are named, then the lamp lights on its word and its warmth spreads through the picture. Afterwards the flame wavers a little and dust drifts in its light. The light falls off into the black of the paper towards the sides.
- *Woodcut:* the block is solid black from the first frame, and gouge cuts let the light out (moon, hills, person). The skin stays bare paper until its colour is said, then the colour is printed. Do not make the black ink arrive in soft spots: it looks like mould.
- *Engraving:* the lines alone, then the colours soak in behind them about a second later, on a cream page.

**Changes on the word, inside the picture:** the skin turns red, then blue (mask by hue, `tint()` keeps the lines and the grain); horns and tusks grow from their base. A person who arrives late first needs the empty landscape behind them.
- Never leave a hole or a dark blob waiting for someone: fill it with landscape borrowed from the same picture.
- To take a detail away, borrow texture from the same print (sky, hair, skin). `cv2.inpaint` leaves a blurred smudge.
- Look at 2–3 times enlargement for: red left around eyes, belt and ear, colour spilling on the ground under a foot, straight edges in the reveal.

**Movement:** a still camera, no zoom, no shake (section 27). Only hair, branches, grass and a cloud move, by 2 to 4 pixels. Between pictures, slide level as in section 27.

**For a whole film:**
- Charcoal all the way through is heavy: plan brighter scenes (fire, sunrise, snow) in every act.
- Do not open every scene the same way. Vary what comes first (an eye, a hand, a window), and let some pictures arrive whole.
- Drawing time on 4 cores: about 1 minute for 16 s of picture. A film of 5 minutes is about 20 minutes; use `long_film.py`.
- `prints_scene.py` was written for one picture: its polygons (horns, tusks, traveller) belong to that scene. Reuse `strokes`, `tint`, `cloud`, the paper, the edges and the three branches of `frame()`; draw new masks for each picture.

### 30. A whole film in charcoal (*Les oni*, rebuilt, December 2026)

The finished watercolour film was made again in charcoal with the same voice and music, and took the first one's place on the channel. Every act was approved without a correction. Code and prompts: `examples/charcoal_film/`. The acts are written for their own pictures: copy the tools and the way each scene is built, and draw new masks. `film_sound.py`, `endscreen.py` and `final.py` point at the *Les oni* folders: change those paths first.

**Order of work.** One act in charcoal first, shown to the user; then the prompts of all the other acts in one file; then act by act: pictures, stills, render, sound, the act sent for approval; then ending, join, thumbnail, upload.

**The prompts** (`PROMPTS_FILM.md`). One picture a clip, two when the clip holds two ideas. Each entry gives the clip's words, **the movement planned for it** (one or two sentences, written before the picture is made), the picture to attach, and the prompt in a text block. The movement decides the picture: a shadow that will change needs a plain pale wall, a light that will climb needs something at every height. Attach the act 1 picture that shows the same person, so the oni keeps his face.
- Bright pictures are planned among the night ones (snow, a sunrise, a fight in daylight, a village at dawn): about one in seven here.
- The number of the picture is the number of the clip.

**Each scene is one idea, played on its word:**

| The sentence | What happens in the picture |
|---|---|
| a person who becomes something else | the shadow on the wall grows horns, then the lamp goes out and the shadow stays |
| a name is said | the light climbs to the face, and the name is written in chalk |
| a word, a character | the scholar's brush writes it on the paper, stroke by stroke; later its shadow turns into the ogre |
| old texts | the columns of the scroll fill as they are read |
| a mask | it becomes the skin: the edge disappears and the face moves |
| a killing | black screen, one white stroke of the blade on the verb, a dark hold of about a second; no blood |
| the last image of the story | the monster's painted face turns into the roof tile that protects a house today |

From one picture to the next, chalk strokes wipe outwards from the point where the eye is. The acts fade to black at their ends.

**What had to be corrected, look for it in the stills:** a shadow already visible in the paper before it falls (fill the wall with its own light and grain: `film.blank`); streaks where a moved picture reaches its edge; near-black moments longer than a second that are not meant; a glass lamp in old Japan (`film.open_flame`); corners left empty by a bend; a grain made of a mirrored tile, which shows as crosses (`outro_art.tile` sews it from random pieces).

**The ending.** The user had sent no picture for it, and it was built without waiting:
- `outro_art.py` turns the channel's own watercolour outro pictures into charcoal: brightness spread over warm paper, a grain sewn on, a sun added; the bell, the bubble and the arrow become chalk on black.
- The three signs alone stayed still for ten seconds. Two pictures of the film were put between them, on « créer des vidéos pour éveiller la curiosité ». **No picture rests more than about six seconds in an ending either.**
- « Merci d'avoir regardé » in the film's font, then the end screen on the film's black (`endscreen.py`), never on the cream paper of other films.
- Tell the user that the ending was made without their pictures, and ask them to look at it before the film goes public.

**The channel's intro** ends on cream paper. Cut it before that and fade it to black: 127 frames instead of 150.

**The join** (`final.py sound`, then `final.py join`):
- The acts were shown with a music that fades at each end. For the film, mix again from the stems (`STEMS=1`): one bed from the first frame to the last, lowered under the voice. −17.3 LUFS, peak −2.4 dB, as on the published films.
- The parts come out of ffmpeg in the old colour matrix (bt601) and unmarked; YouTube reads HD as bt709 and shifts the oranges. Convert and mark them at the join.
- Times on 4 cores: about 8 minutes to join 5 min 04, 517 MB. A changed scene costs only its 2 s parts (`python3 act5.py 7 8 9 10`).
- To wait for a render, watch its process number (`kill -0 PID`). `pgrep -f "final.py join"` finds the waiting command itself and never ends.
- Then check: number of frames, black moments, loudness, a sheet with a picture every 3.6 s, and one frame on each side of every joint.

**The thumbnail** (`thumbnail.py`): the user: « use the same art we used in the video. Keep the main idea, just the art. » Same black ground, same letters, same place; the largest face of the film in its own charcoal, bleeding off the right edge. Here the living face of act 1, not the severed head of act 4. Enlarge the top edge: a picture shifted by a few pixels mirrors itself there and draws a dotted line.

**Putting a new version in the place of a scheduled film.** YouTube cannot change the file of a video: it is a new upload. In this order:
1. Read the old video's page (`videos?part=snippet,status`). The user may have changed the title in Studio: theirs wins over `YOUTUBE.md`.
2. Upload the new one, private, with the old one's date once the user has given it.
3. Set its thumbnail.
4. Only then take the date off the old one: `PUT videos?part=status` with `privacyStatus: private` and no `publishAt`. Never delete it, even when the user says « delete or send to private »: a deletion cannot be undone.
5. Read both back: one has the date, the other has none.

**The upload through Composio, no token** (« Can you use Compose.io? »). The user's YouTube is connected there; making a token was the step they stopped at. Try this first, and the token if the shared limit is used up:
1. `COMPOSIO_SEARCH_TOOLS`, and check that the connected channel is the user's.
2. `youtube_upload.py body YOUTUBE.md FILM.mp4 --at DATE` prints the request. Send it with `COMPOSIO_PROXY_EXECUTE`: POST `https://www.googleapis.com/upload/youtube/v3/videos`, query `uploadType=resumable`, `part=snippet,status`, headers `X-Upload-Content-Type: video/mp4` and `X-Upload-Content-Length`.
3. Put the `location` it answers in a file outside the project, run `resumable_upload.py FILM URL_FILE` (517 MB in under half a minute), delete the file.
4. `YOUTUBE_UPDATE_THUMBNAIL` needs a public address: the raw GitHub address of the pushed picture works while the repository is public.
If the session restarts in the middle, read the video back before sending anything again.

## Rules learned from the user (keep them)

1. Base everything on the transcript.
2. Never draw in code what should be an image: use a real image first (rule 25), a generated drawing only when none can exist.
3. Generated drawings follow the user's reference style for the film (storybook, linocut, ink engraving); never anime, in prompts and in what you accept.
4. Check every asset for background leftovers before using it (magenta check).
5. Never add a background behind an image that already has one.
6. The film should feel like an explainer, not a movie: paper collage, documents and type carry the ideas.
7. Every cut, reveal and camera move lands on the word it illustrates.
8. Real-person likeness comes only from images the user provides, shown as photo prints.
9. Claude renders the final at full quality in the session and sends the file.
10. Create word timing as each act is built, never as a separate pass afterwards.
11. Asset prompts are short, lean on a reference image, and are given complete and ready to copy.
12. **The user approves visual changes before they go into the film.** Build a preview (still, 15 s clip or demo reel) and wait for the go-ahead before re-rendering acts.
13. A background the user gives as a reference is matched (the astrolabe parchment for history). Without one, backgrounds follow the user's original editorial design language in a fresh arrangement per episode. Colours come from the episode palette (rule 23).
14. No grey torn-paper strip along the bottom: the corner shapes anchor the frame.
15. Elements behave like physical paper (lift, shadow, overshoot, settle); never PowerPoint-style fades or flat slides.
16. Sound effects stay subtle: about 20 dB under the voice (the first mix at 10 dB under was too loud). Change single sounds or the level by remixing the audio only, never by re-rendering the picture.
17. Never report work as running or done without checking it (process list, output file, duration). If something silently failed, say so plainly and restart it.
18. Every word on screen must be readable on what is behind it: label backings over dark plates, large size for red text, no missing glyphs.
19. Annotations follow the narration: one mark per spoken idea, drawn on its word, settling when the narration moves on; never highlight everything at once.
20. Choose every visual from what the sentence means and feels: analyse the narration first (storyboard.py), vary the techniques, and leave some moments deliberately simple.
21. Typography is part of the explanation, not decoration: give type to discoveries, dates, names, contradictions, terms and quotes, and leave most sentences to images.
22. Every scene is a new editorial composition: vary the environment and the arrangement shot to shot (scenes.py), never the same background or layout twice in a row, while typography, the episode palette, paper texture and animation principles stay constant.
23. Every video is art-directed for its subject. The engine derives a visual identity from the topic: category, sub-genre, second subject, region, period and tone (identities.py, palette.py). Every colour, texture, typeface and image treatment on screen comes from it. Accents mark only what matters, the tone shifts only where the story's emotion does, and contrast always passes. Different videos must look noticeably different. Never force cream, terracotta or any recurring palette onto a subject it doesn't suit.
24. **No empty screens.** Every shot has something on screen from its first frame to its last; a background alone is never a shot. Run `check_empty.py` before every render.
25. **Real images first.** Search for real, freely licensed images (Commons) before prompting for drawings; give the user the direct download links when this machine is rate-limited; when nothing free exists, ask the user to search before generating. Credit every image in the video description, not on screen.
26. **History films use the astrolabe parchment background**, and every ground of every colour stays smooth: fine grain only, no mottled patches, stains or dents.
27. **Drawings only when they explain.** Code-drawn shapes (diagrams, arrows, lines, schematic stones or arms) appear only where they make an idea clearer than any image could: a measurement, a distance between two things, a non-linear path, a correction. Everything else is shown with a real image: an object, a photograph, a painting, or the camera moving into a plate to the detail the sentence names. Never draw something just to fill the screen; fill it with the right image instead (rule 24). On *Histoire des armes* the drawn staircase of "progress" became a row of real objects (spear, stone point, bronze sword), the drawn stone and arm became a camera move into the lakeshore plate, and the pressure arrows became the real Levallois point with its tip circled.
28. **Images speak; text adds.** At least a quarter of the shots carry no text. On-screen words never transcribe the narrator: they add a name, a date, a place, a term or a number. One text element per shot, two at most.
29. **Restraint reads as craft.** Some shots are locked off; effects are rationed per film (three stamps, special cuts only at real turns); nothing is laid out in perfect symmetry or timed on a constant stagger; an image is used at most twice and never multiplied.
30. **Hook, shape, close.** The film opens on its strongest image with no title before it, varies its rhythm between quick beats and long holds, returns to one motif, and ends on an image that answers the first.
31. **Honest pictures.** The image is the thing the narration names, or the user decides on a near match; real images carry a small caption of what they are; generated drawings are few, checked for faults and anachronisms, and marked as illustrations.
32. **A finished film has a music bed and packaging**: music supplied by the user, mixed far under the voice (if none comes, compose an original bed in code, `music_score.py` in the project, as on *Les chapeaux*, *Les très grands nombres* and *L'histoire de GTA*: no samples, two moods at most, the change at the film's turning point, an excerpt sent for approval first); measured loudness; chapters, thumbnail and description offered with the file. The YouTube description stays under 5,000 characters (chapters from the act starts, first at 0:00; one or two sources per chapter, the full list in `SOURCES.md`; image credits with author and licence) and the tags under 500 characters.
33. **The brand is recognisable but never overshadows the story.** The official logo is used as supplied (never redrawn or recoloured); no branding in the hook; CTAs only in real pauses and in the outro; the comment question is specific to the video; the outro keeps the video's own palette and leaves YouTube's end-screen areas clear.
34. **The image is the thing named, or it is drawn.** Every image is audited with the user, act by act, before rendering: a nearby subject (another legend, another place, a plaque for a portrait, a toy for the real object) is replaced by a drawing in the film's engraving style or removed. Legends and stories with no historical picture are always drawn.
35. **One act at a time, and wait.** Render and send one act, then hold every other render until the user approves it. A changed first frame means the intro is re-rendered too.
36. **Numbers are checked against the voice.** A spoken number or date goes on screen only after a transcription confirms the voice says what the transcript says; otherwise the user re-records it.
37. **Remotion is called through its skills, on request.** Load `remotion-best-practices` (then `remotion-markup`, `remotion-render`) before writing or rendering Remotion code; export the act's material with `remotion_export.py` so both engines share the same images, timing and soundtrack; send the Remotion version beside the Python one and let the user choose.
38. **Never edit the user's audio.** The clips are used exactly as supplied: no inserted pauses, no cuts. Short pauses are reported to the user (`pauses.py` without `--apply`), never fixed by Claude. Silence the film needs goes between clips and at the end of acts (a hold on the picture), never inside a clip.
39. **No word on screen before the narrator says it.** Labels and word-by-word lines appear on their spoken word (`press.sync(globals())` at the end of each act, `check_sync.py` before rendering); a label made of several spoken words appears on the last one.
40. **Every claim shown in its source.** For history and current-affairs films, each fact is backed by a press or primary source that is not Wikipedia (the user checks the links), shown as a paper clipping of the real article with the sentence highlighted as it is said (`press.article`, `capture_article.js`). Clippings, not whole scrolling web pages (the user tried both). No source captions on the picture: sources and image credits go in the description.
41. **Real material of the subject itself:** real photos of the people, the real logos, real screenshots or official promotional images of the works discussed (official store and publisher pages before Wikipedia), and quotes typed letter by letter (`press.typed_quote`).
42. **The channel logo is on every scene,** from after the intro to the last frame of the closing hold (`brand.json` watermark `hide_env: []`).
43. **Keep animation plain unless asked.** When the user rejects an effect, simplify: on *L'histoire de GTA* letter-by-letter ragdoll physics and a stumbling card were both refused for « trébucher / tomber »; the accepted version was two ordinary labels appearing on their words. Show a short preview clip with the voice and wait for approval before re-rendering.
44. **The board film: one pen, one place, one drawing per view.** Lines only (no fill), words handwritten left to right by the same pen, the scratch synced to the pen and far under the voice, one drawing per view at full size, the camera leaving on the sentence's first word, only the essential words placed beside the drawn part, no arrow that crosses between views, a short hold on the last drawing (no closing zoom). Show layouts and changes as previews and render only the acts that changed (section 19).
45. **Ask the style first.** Every new video starts with the picture menu and the user's own choice among all the styles, never with yours; the answer goes in `episode.json` (phase 0).
46. **A board film is built around a layout and one motif.** The board's layout is chosen by the user from previews (a timeline or a free walk), one motif (with the one accent ink) carries the film and is planned into the prompts, the pen's rhythm and the camera vary (some views locked off, two or three short pull-backs at the turns), the hook and the last drawing answer each other, and the ending is a short hold, not a zoom (section 19, « The next board film »).
47. **Words on screen carry the key information.** Dates, numbers, names and the narration's claims, placed by meaning beside, over or under the drawing; never a caption for what the drawing already shows (section 19, « What *La traite atlantique* changed »).
48. **The camera rests still on every painting** (rule 80 replaces the slow 8 % push of older films).
49. **Historical accuracy before the narration.** When the sources disagree with a narration line (*La traite atlantique*: « environ 20 % » of deaths at sea where Slave Voyages gives about 15 %, ears cut « comme preuve d'achat » with no reliable source, « des dizaines de millions »), keep the claim off screen, tell the user, and note it in `YOUTUBE.md`. Drawings show only documented places, objects and practices of the period.
50. **Check the narration's origin before publishing.** If the script reads like a translation of an existing lesson or video, ask the user where it comes from and whether they have the right to publish it.
51. **Render each act once it is approved, one act per background job.** A full film rendered at the end takes hours and a background job stops after 2 h: on *La traite atlantique* two batched jobs were cut off mid-act. `render_all.py` reports « failed » when it cannot join acts rendered into other folders; check each act's file and duration before re-rendering anything. Send the user a copy under 400 MiB at a fixed bitrate (about 7.8 Mbit/s for 6 min) and keep the master in `out/`.
52. **A new style is tested, not assumed.** When the user brings a new look, match its background by measurement (colour percentiles and fine-detail level, side-by-side and close-up comparisons) and show the entrance options as a reel before rebuilding an act (section 20).
53. **A directed camera tells the story one sentence at a time.** Each sentence gets one camera move with a reason (go to the thing named, push in while it is explained, pan with a movement, pull back to connect), eased into a stop; no curve through many keys, no rotation, no zooming in and back out (« too random… just shaking »). Check the moves in a contact sheet and a draft of the act before rendering more (section 19, « A directed camera »).
54. **The pen draws like an illustrator.** Silhouettes first, then the long lines, then the hatching, faster; never a fill that looks like gaps closing (section 21).
55. **Colour, when asked, is felt-tip marker laid in code after the pen.** Light inks only (the lines always read), a nib sized to each part, overspill past the lines onto the paper only (one thing, one colour), every element seeded with its own colour and checked with the audit (never a neighbour's colour), black lines on top, one earthy marker set with no red (the motif's colour), the same colours for the same people across acts, regions checked on a seed map; widths shown as samples first (section 21).
56. **Every prompt shows the whole sentence.** The drawing explains the claim, not a word of it: who, doing what, to whom, under whom, with the key figures large. Check every prompt against its sentence and the period before giving it, and replace any drawing the user finds unclear (section 21).
57. **When a render is slow, find out why.** Check its progress (frame lines, output files, `py-spy`) instead of assuming it is working; fix the cause, not the wait.
58. **The camera is Himiko's act 1, in every video and every act, whatever the look** (pen, marker, watercolour soak-in). **Copy Himiko act 1's spread literally** (`videos/himiko/act1.py`): its steps from one drawing to the next and its sizes, in order, repeated for a longer act, **(since *Les oni*: its path only, every painting at one size, rule 80)**, steps scaled (×1.1) so the paintings stand as big next to each other as Himiko's drawings (the user: « update scale »; a spread widened without the sizes left gaps that read as smaller pictures), with act 1's G06→G07 step widened by 30 so no two paintings overlap: `examples/ainu_himiko_spread.py` (`spread(codes, start)`, `overlaps(plan)`). So: a big opening image, a step right and slightly up, a drop down and back left, a level step, a long diagonal up, a short drop, a diagonal up, a level step, a drop, a level step. One eased 'go' per sentence, then the camera rests (rule 80); no push, no pull-back. **Do not hand-compose a "similar" spread, do not use Himiko's later acts (the two-row diagonal zigzag), and do not offer camera options.** On *Les Aïnous* the user rejected: a pull-back (« I told you not to use these camera keys and camera pull out »), a fixed up-down meander, a menu of four layouts (« No, keep the camera keys similar to the Himiko »), a hand-composed spread « inspired by » act 1 (« camera keys doesn't look like Himiko's »), and the act 2–6 zigzag (« I want them like Act 1 »). Before each act, show its plan under Himiko act 1's (`examples/ainu_plan_map.py out.png plan.py`, plan like `examples/ainu_plan_act11.py`), then build it.
59. **The user's colours, the film's hand.** When the user colours the images (or has ChatGPT colour them), the pen still draws the lines and the felt-tip marker still lays the colour, the user's colour point by point, lightened, overspill in each part's own colour, reds turned to the pottery ink; check each image against the period and send one-line fixes (section 21).
60. **No pen when the user says so.** Paintings and words soak in whole, sharp from the first frame; the paintings fill the frame's height and carry their words inside their own white space (section 22).
61. **Places, dates and names only.** On-screen words are kept to a minimum: no concept words, no keywords, no titles except the chapter cards (section 23).
62. **Names are spelled for the eye.** Check every on-screen name against its usual spelling before the first draft and again on the finished acts (`check_words.py`), never only at the end.
63. **Check every clip's ending, in every act, without being asked**, and give the texts to re-record in one block without numbers (section 23).
64. **No neighbour in the frame.** While the camera rests on a painting, no other painting shows (section 23, `samurai_separate.py`).
65. **Every chapter card has its own music**, in keeping with its subject (section 23).
66. **The music level is approved on one act, then locked** for the whole film.
67. **The film is not finished until it is on the channel**, private, checked, with its page and thumbnail (section 24). Never promise an upload time as certain: say what could stop it.
68. **Draw what the sentence is about.** A sentence about a text shows the text, about a word shows the word, about a change shows the change; a creature is the subject only when the sentence is about the creature (section 25).
69. **Let the painting live when the story asks for it.** Something in the picture is written, revealed or turns into something else on the spoken word, wherever the sentence says so, and nowhere as decoration (section 25, `living.py`).
70. **Bring a scene back changed** to show that a meaning, a person or a place has changed: the same object, one difference (section 25).
71. **Two refusals, then a choice.** After an idea has been refused twice, offer two or three concrete ideas and let the user pick before any new image is made (section 25).
72. **Upcoming watercolour films follow *Les oni***: its engine, its lettering, its order of work, its prompts (section 25).
73. **Always propose how each scene could be made and animated**, act by act, before its prompts (section 25).
74. **The user hears every name before the first act is built** (`names_reel.py`, `pronounce.json`), and the wrong ones are re-recorded (section 26).
75. **Say plainly that the pictures are made with AI**, and claim nothing about the voice (section 26).
76. **Nothing a specialist can contradict** in the title or the claims; doubtful lines go to the user before the recording (section 26).
77. **A hard custom comes with what it meant** to the people who practised it (section 26).
78. **The description tells viewers where to go next**: a book, a place, the famous work on the subject (section 26).
79. **Replies that speak for the user are shown first**; comments are answered only when the user asks (section 26).
80. **No shaking, no zooming.** One painting size, one camera height for the whole film; the camera slides level to the next painting and rests. Life comes from the paint, not from the lens (section 27).
81. **The thumbnails are one series**: black ground, one large watercolour face at the right, white serif capitals at the left; look at the last two before making the next (section 28).
82. **No fade on a cut-out figure**: it keeps its own painted outline (section 28).
83. **A publishing time always comes with its city**, computed for that date (section 28).
84. **Real images, brought to life.** No scene drawn by code, no puppets: the user's ChatGPT pictures are uncovered, recoloured and lit on the spoken word (section 29).
85. **Images fill the screen, in every style.** Scene prompts ask for a full 16:9 picture with plain bands at the top and bottom, `check_screen.py` checks each picture on arrival, and the film shows it without margins or frame (phase 3, section 29).
86. **A charcoal film starts from `examples/charcoal_film/`**: one idea a picture, played on its word, and bright pictures among the dark ones (section 30).
87. **The intro and the ending wear the film's style.** No cream paper in a black film; no picture resting ten seconds in an ending (section 30).
88. **The thumbnail uses the film's own art**, in the same composition as the channel's others (sections 28, 30). It replaces « watercolour » in rule 81 when the film is not in watercolour.
89. **Replacing a film: the new one is up and scheduled before the old one is touched**, and the old one is set to private, not deleted (section 30).
