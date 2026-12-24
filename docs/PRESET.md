# Preset + Posts (Studio)

Admin tool for **Rocketbox’s own promo** ads (not customer SMM workflows).

- **Preset** — coded formula (Ruby subclass, no index/show). Base [`Preset`](/app/models/preset.rb) holds shared size (9×16), scene helpers and image resolution; each preset is a subclass (e.g. [`Preset::GuidePromo`](/app/models/preset/guide_promo.rb)) with hard-coded CTA and scene formula. Referenced by slug (`guide-promo`). Guide promo formula: before → (overlay → frame)×n → CTA; 1..n selected rules → matching scenes.
- **Post** — DB entity. References a preset by slug; settings are source image and sequence of rules. Optional per-gap transition videos (`PostTransition`); missing ones cross-fade. Generated key frames (`PostFrame`) and MP4 renders hang off the post. Studio views: Preview (continuous timeline, default), Scenes (film strip), Frames (still versions). Rendered to MP4. Full CRUD in Studio.

## Where

Studio lives under `/internal` with `?vertical=` ([`Vertical`](/app/models/vertical.rb): `barbershops`, `language-schools`). `/internal` opens the last vertical hub or a picker.

Sidebar → **Studio** (current vertical):

| Tool | Path | Notes |
|------|------|--------|
| Media bank | `/internal/media_bank?vertical=` | Tagged reference photos (`Folder.bank` → vertical subfolder) |
| Articles | `/internal/articles?vertical=` | Research markdown (+ attachments); agents curl `.md` — see [ARTICLES.md](./ARTICLES.md) |
| Guides | `/internal/guides?vertical=` | Read-only outline browse (drafts included); edit via ActiveAdmin / agents |
| Posts | `/internal/posts?vertical=` | CRUD, scene preview, settings, MP4 export |

Open locally while signed in as admin. Example: http://localhost:3003/internal/posts?vertical=barbershops

## Guides

One published guide per vertical. The cloth cover sits on the vertical hub ([`/:vertical`](/barbershops), [controller](/app/controllers/verticals_controller.rb)); promo + contents at [`/:vertical/guides/:slug`](/barbershops/guides/barbershop) ([controller](/app/controllers/guides_controller.rb)). `/:vertical/guides` 301s to the hub. Studio browse (admin, app frame + outline tree): `/internal/guides?vertical=` ([controller](/app/controllers/accounts/guides_controller.rb)) — read-only; same chapter/rule body as public. No Studio create/edit forms — edit via ActiveAdmin, `bin/rails runner`, or agents. Each guide has a `vertical_slug` (`barbershops`, `language-schools`). Legacy `/guides` 301s to the default hub; `/guides/:slug` 301s to the vertical guide path.

Agent Markdown at the public path plus `.md`. No auth. Example:

```bash
curl -s "https://rocketbox.plus/barbershops/guides/barbershop.md"
```

Textbook PDF at the same path plus `.pdf`. No auth. Cover, contents, chapter pages, rules, callouts, and before/after figures, printed with Ferrum. Layout is Tailwind HTML. In the PDF, Markdown `**bold**` is the yellow highlight; italic stays italic. Example:

```bash
curl -OJ "https://rocketbox.plus/barbershops/guides/barbershop.pdf"
```

Use `http://localhost:3003` or `https://dev.rocketbox.plus` locally. The page is [`show.md.erb`](/app/views/guides/show.md.erb): title, slug, chapters, each rule (number, title, body, image prompt), callouts, a checklist PDF link when one is attached, and before/after example image URLs when present. Admins also see the prompt in the rule’s admin-link menu.

Public cover ([`_cover.html.erb`](/app/views/guides/_cover.html.erb)) uses `guide.cover_color` (`Guide::COVER_COLORS`: teal, indigo, rose, violet, slate; default teal) and overlays the seeded `character` [`PostSticker`](/app/models/post_sticker.rb). Chapters interleave [`GuideRule`](/app/models/guide_rule.rb) and [`GuideCallout`](/app/models/guide_callout.rb) via [`GuideChapter#entries`](/app/models/guide_chapter.rb) (shared `position`). Kind `important` shows the same character sticker; callout/rule CRUD in ActiveAdmin → **Guide Callouts** / **Guide Rules**. Optional rule dimensions (`priority`, `money_cost`, `time_cost`: 1–3 or blank): priority stars under the title via [`_rule_dimensions`](/app/views/guides/_rule_dimensions.html.erb); money/time in a labeled right panel via [`_rule_cost_time`](/app/views/guides/_rule_cost_time.html.erb) (desktop aside; mobile collapsed `<details>` after the rule body) from [`_rule_section`](/app/views/guides/_rule_section.html.erb). Blank dimensions are omitted. A rule may have one attached PDF (`has_one_attached :pdf` on [`GuideRule`](/app/models/guide_rule.rb)); the chapter page shows a download under the body ([`_rule_section`](/app/views/guides/_rule_section.html.erb)). Agents attach it with `update_guide_rule` (`pdf`, `pdf_filename`, `purge_pdf`) — see [MCP.md](./MCP.md). No extra table: Active Storage holds the file. Chapters with `under_construction: true` show a yellow/black hazard callout ([`_under_construction.html.erb`](/app/views/guides/_under_construction.html.erb)) and a WIP mark in Contents — use for planned empty chapters instead of leaving them silently blank. Semantic search (typeahead + results) is documented in [GUIDE_SEARCH.md](./GUIDE_SEARCH.md).

**Rule cross-links:** in a rule body, link another rule in the same guide with Markdown `[label](rule:83)` or `rule:some-slug` ([`GuideRuleLinks`](/app/services/guide_rule_links.rb)). Rendering ([`render_guide_markdown`](/app/helpers/application_helper.rb)) shows `#83 Title` as one link to that rule’s **chapter** URL + `#rule-{slug}` (rules stay in-page anchors, not standalone pages or Contents nav destinations); old `#rule-{number}` anchors still resolve via an alias on the rule section. Saves validate that every `rule:` target exists in the guide. Rules use FriendlyId (`:slugged`, `:finders`, `:history`, scoped to the guide) like workflows.

## Post settings (right panel)

Per post:

- **Preset** — coded preset slug (`guide-promo`)
- **Source image** — Media bank item id chosen from the dropdown — this is **v0**
- **Rules** — ordered sequence picked from the guide’s rules (add / remove / reorder)

Gaps between shots use an uploaded video when one is attached for that transition scene; otherwise a cross-fade. In **Scenes**, open a transition scene to upload/replace/remove its video.

CTA text/href stay hard-coded on the preset subclass (read-only in the panel). Overlay copy comes from [`GuideRule`](/app/models/guide_rule.rb) rows for that guide, not from the post.

**Save**, then **Render video**. When the job finishes, **Download** the MP4.

The show page defaults to **Preview**. Tabs (in order):

| View | Param | What |
|------|-------|------|
| Preview | (default / no `view`, or `view=preview`) | Continuous playback — one stage + scrubbable timeline; optional `?scene=` for initial seek only; play/scrub leave the URL alone |
| Scenes | `?view=scenes` (keeps `?scene=`) | Film strip — every scene at once; select a transition to edit its video |
| Frames | `?view=frames` (`?scene=v0` / `v1` / …) | One still preview; toggle still versions (source + generated frames) and the rule/prompt that made each |

**Preview segments** = one per filmstrip scene, in order. Durations all come from [`Preset::GuidePromo::ANIMATION`](/app/models/preset/guide_promo.rb): stills `still_hold_s`; CTA `cta_hold_s`; overlays `card_s`; transitions use uploaded video duration (blob metadata, else 1s) or `transition_fade_s` for the xfade stand-in. Overlay segments scrub the same GSAP timeline as the MP4 path. Right-panel settings apply to the whole post.

Changing **source** destroys all `PostFrame`s (and renders). Changing **rules** keeps frames whose rule is still selected (re-indexed), drops frames for removed rules only, and clears renders. Uploading or removing a transition video destroys renders only.

## Key frames (`PostFrame`)

Each generated still after a rule is a `PostFrame`: `position` (1 = v1, 2 = v2, …), `rule_number` (how it was made today), Active Storage `file`. Scenes hold the bank `LibraryMedia` or `PostFrame` records directly. Source id stays on the post; frames live on the post. Image prompts live on [`GuideRule#prompt`](/app/models/guide_rule.rb) (`.md` dump inline; admin-link menu on rules for admins).

### Agents

Given a post URL, curl its Markdown first (same path + `.md`, public, no auth). It lists source, ordered rules, each rule's prompt, and which frames are missing. Full generate-and-attach procedure: [POST_FRAMES.md](./POST_FRAMES.md).

## Guide promo defaults

[`Preset::GuidePromo`](/app/models/preset/guide_promo.rb) ensures an empty Post via `Post.ensure_defaults!` (no source, no rules, no frames). Pick a Media bank source and rules on the post; generate frames after that.

With a source and rules but no frames yet, overlays stack on that source, then the shared CTA; uploaded videos or cross-fades run between those frames in the MP4 once frames exist.

Scene formula once filled in: before → (overlay → transition → frame)×n → CTA. CTA: comment “guide” → `/barbershops/guides/barbershop`.

## Stickers

[`PostSticker`](/app/models/post_sticker.rb) rows belong to a preset slug (CRUD in ActiveAdmin → **Post Stickers**). Seeded PNGs live under [`db/seed_assets/post_stickers/`](/db/seed_assets/post_stickers/). Guide promo uses:

| Slug | When |
|------|------|
| `confused` | Flies in from the bottom at the **start** of the **still** (`confused_at_s`, 0s) before each rule overlay and stays; the overlay opens with it settled |
| `idea` | Replaces confused **in place** (same slot) at the overlay start; with the rule card and star burst Lottie for **2s** (`card_s`, card tilted ~5°) |
| `character` | CTA / last frame beside the guide |

Entering an overlay is a **hard cut** (no cross-fade) so the fly-in replaces the old rule fade-in. Confused lands during the preceding still, so at the cut idea **crossfades in the same bottom-right slot** and the rule card **fades in place** (no slide-up). Film-strip preview shows the settled card+idea (and CTA character) state; continuous **Preview** and MP4 scrub the same **GSAP** timeline via Ferrum (`window.sceneAnimation.seek`).

### Overlay motion

One Stimulus controller: [`guide_promo_controller.js`](/app/javascript/controllers/guide_promo_controller.js), with explicit targets for the stickers, card and burst. Studio Preview and the public `/internal/posts/:id/canvas?vertical=…&scene=…` page load the same scene partials and normal import-map assets. Ferrum visits that URL, waits for `window.sceneAnimationReady` (including Lottie initialization), then drives `window.sceneAnimation.seek(seconds)`. Rendering needs a running Rails server; `RENDER_BASE_URL` overrides the default (`http://localhost:$PORT`, port 3003 by default, or `https://rocketbox.plus` in production). `animate=false` requests a static scene. Canvas is public; post editing and rendering actions stay admin-only. Params + scene holds live in [`Preset::GuidePromo::ANIMATION`](/app/models/preset/guide_promo.rb):

- Scene holds: `card_s`, `still_hold_s`, `cta_hold_s`, `transition_fade_s`
- Motion: fly in/out (confused `fly_out_s` / idea `fly_in_s` / card `fly_in_s` are the in-place crossfade)
- Easing (GSAP names: `linear` → `none`, `power2.out`, …)
- Shared sticker slot from `confused` placement (`bottom_cqi`, `right_cqi`, `width_pct`); card `rotate_deg` only (no `from_y_pct`); character `left_cqi`
- Character on CTA

Edit `ANIMATION` in code; scrub on a post’s Preview tab.

## Rendering pipeline

| Stage | Status | How |
|-------|--------|-----|
| Still + CTA frames | Live | Ferrum HTML/Tailwind ([`Layer.screenshot`](/app/models/layer.rb)) |
| Overlay sticker motion | Live | Same Stimulus animation as Preview; [`Layer.screenshot_timeline`](/app/models/layer.rb) visits the Rails canvas URL and seeks `window.sceneAnimation` |
| Transitions in Scenes | Live | 50/50 still stand-in, or the uploaded video when set |
| Continuous Preview | Live | Timeline segments + scrub/play ([`post_preview_controller.js`](/app/javascript/controllers/post_preview_controller.js)) |
| MP4 assembly | Live | [`PostRenderJob`](/app/jobs/post_render_job.rb) — animated overlays; hold stills/CTA; hard-cut into overlays; between other shots insert [`PostTransition`](/app/models/post_transition.rb) video or `xfade`; attach to [`PostRender`](/app/models/post_render.rb) |
| AI transitions (Kling / Runway) | Later | Generated clips in place of uploads / xfade |

MP4: render from the settings panel → `GET /app/post_renders/:id`

## Local run

```bash
bin/dev
# sign in as admin → Studio → Posts
# pick a Media bank image (by id) in the post’s source dropdown → Save → Render video
```

Ferrum needs Chrome/Chromium (same as Layers). ffmpeg on PATH for real MP4s (`RENDER_MEDIA=1` in tests). Tests mock ffmpeg unless that flag is set.

## Media bank

Seed / sync: `bin/rails media_bank:seed`, `media_bank:export`, `media_bank:import`. Browse/upload at `/internal/media_bank?vertical=` (group by shop, filter by tag; each shop heading is a `#slug` deep link); open an item to set tags. Index delete removes the tile in place (scroll stays). Posts pick bank items from the source dropdown. Tags include `barbershop`, `storefront`, plus shop slugs.
