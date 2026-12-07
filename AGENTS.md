# Rocketbox

Rocketbox handles marketing for small businesses while owners keep doing their craft.

## Product

**Pitch:** We handle marketing for you while you work.

**Loop (once live):**
1. One-time setup — crawl the business website and social presence
2. Owner sends media during the day (Telegram or WhatsApp; more connectors later)
3. Fully automated Instagram publishing — Reels, Stories, and feed posts
4. Owner can delete anything they dislike after it goes live (typically after work)

**Not the homepage story:** Setup/run mechanics stay off the public marketing surface. Ads target specific verticals (barbershops, salons, etc.); the site speaks to “your business.”

**Current go-to-market:** Primary product is the barbershop **business audit** (`Product::AUDIT` on [`User#product_intent`](/app/models/user.rb); see [AUDIT.md](./docs/AUDIT.md)). Public CTA “Get started for free” goes to [`/barbershops/audit`](/app/controllers/audits_controller.rb) (landing + web quiz); `/sign_up?product_intent=audit` remains for the WhatsApp path. SMM onboarding and public pricing are paused (no SMM subscriptions sold yet); `/pricing` 301s to `/`. Stripe billing internals stay for later.

**Public landings:** `/` and `/:vertical` are half-empty shells (audit GTM; keep guide links + audit CTA). Parked SMM home/hub content lives in the admin storybook at `/internal/storybook` ([controller](/app/controllers/accounts/storybook_controller.rb)). Vertical hubs: `barbershops`, `language-schools` ([Vertical](/app/models/vertical.rb)). Admin Studio lives at `/internal/...?vertical=`.

**SMM media pipeline:** How SMM media gets produced: workflows read media from folders, run it through transformation steps and land the results in folders (Ready by default).

**Folders** ([model](/app/models/folder.rb), browsed at `/app/library/:root(/:child)`): one global table; each folder's `kind` says what it holds: media, prompts or reviews. Top-level folders (Inbox, Photobank, Ready, Prompts and Reviews are seeded) hold subfolders one level below of their kind (`inbox/interior`, `photobank/logo`, `ready/stories`, `prompts/shots`, `prompts/styles`); Reviews holds every review itself. Top-level folders never move. Media landing in the Inbox root is filed by the seeded **Inbox sort** workflow (`Workflow::InboxSort.ensure!`): a Sort step ([transformation](/app/models/transformation/sort.rb)) picks an Inbox subfolder with a vision model (Misc if none fits) and moves the same media there. Ready (or Prompts, for prompts) is where a step with no output folder lands. Every media, prompt and review is in exactly one folder; workflow folder nodes point at folders, and a folder's page lists the workflows reading and writing it.

**Transformations** ([model](/app/models/transformation.rb), types under [transformation/](/app/models/transformation/)): a named processing step (type, prompt, options, layer steps), owned by one workflow step and edited in the workflow's inspector ([controller](/app/controllers/accounts/transformations_controller.rb)). Its type is picked from the workflow's + Add popover and fixed once created, and says which item kinds it takes and makes (an LLM takes prompts and writes one). Every run is a `TransformationRun` of polymorphic input items and result; a generated media's page links to the step that made it.

**Workflows:** the media pipeline — a graph of folder (media, prompt or review), media and transformation step nodes, typed edges carrying items of one kind, with colored Markdown sticky notes beside them, edited and run on a flow canvas at `/app/workflows` (drawn by [flow_controller](/app/javascript/controllers/flow_controller.js)); inspired by n8n, ComfyUI, Zapier and friends. A media's page can run it in a workflow starting from its folder. See [WORKFLOWS.md](./docs/WORKFLOWS.md). Given a workflow URL, curl its `.md` first: graph, step settings and runs in one page ([how](./docs/WORKFLOWS.md#reading-a-workflow-agents)).

**Tags** ([model](/app/models/tag.rb), managed in ActiveAdmin): global labels on media, many per media, shown as `#name` pills ([partial](/app/views/accounts/tags/_tag.html.erb)) and edited on the media page. A workflow node's `tag_ids`: a media folder gives only media with all of them, a step sets them on what it makes. A media folder can also filter by `media_type` (images, videos or any), set beside its Take.

**Jobs** ([model](/app/models/job.rb), at `/app/jobs`, also in ActiveAdmin): an account's pieces of customer work, e.g. two photos of the same customer; a media belongs to at most one, and media generated from it keep it. Named `Job N` by default and shown as green `@job_n` pills ([partial](/app/views/accounts/jobs/_job.html.erb)) beside its tags; on the jobs page, drag media between jobs or onto the New job area; a job left empty is deleted, its posts count going to where its last media went. Each job counts how many rubric posts its media got (`posts_count`).

**Schedule** ([model](/app/models/rubric.rb), at `/app/schedule`): rubrics, each a recurring series of Instagram stories, reels or feed posts from one media folder (optionally only its media with all of some tags) on a cron or plain-English schedule (`every weekday at 9am`), colored and previewed on a month or week calendar. Auto-publish is off by default; when on, each due time publishes media the folder hasn't posted yet as a `RubricPost`, from the least-posted job first to keep content diverse, and stops once none is left, the history of what went out when.

```mermaid
flowchart LR
 Inbox[/Inbox/] --> InboxSteps[Steps] --> Photobank[/Photobank/] --> Steps --> Ready[/Ready/] --> Scripted[Scripted steps] --> Stories[/Stories/]
 Prompts[/Prompts: shots, styles/] --> Steps
 Prompts --> LLM[LLM steps] --> Prompts
 Layers[/Layers/] --> Scripted
 Reviews[/Reviews/] --> Scripted
```

## Production
- URL: https://rocketbox.plus
- Runner: `bin/kamal app exec --reuse "bin/rails runner '...'"` (aliases: `bin/kamal console`, `shell`, `logs`; see [DEPLOY.md](./docs/DEPLOY.md)).

## Dev
- Local: http://localhost:3003 (`bin/dev`)
- Tunnel (public webhooks): https://dev.rocketbox.plus (`make tunnel`)
- Tests mock ffmpeg media rendering; `RENDER_MEDIA=1 bin/rails test` renders for real (CI does).
- Don't use the browser to test changes unless the user explicitly asks.
- Data-only changes (backfills, renames, reseeding rows) go in a data migration (`bin/rails g data_migration name` → `db/data/`, [data_migrate](https://github.com/ilyakatz/data-migrate)), not `db/migrate`; schema migrations are for structure only. Run with `bin/rails db:migrate data:migrate`.

**No backwards compatibility.** The service is new and still in the making — no active users yet. Prefer deleting and reshaping over redirects, aliases, or dual-path support.

## UI / Tailwind
Prefer built-in scale utilities over arbitrary values (`rounded-[10px]`, `min-w-[10rem]`, `px-[18px]`, …). Use the nearest step (`rounded-lg`, `min-w-40`, `px-4.5`). Keep arbitrary values only when nothing on the scale fits (e.g. mockup micro-type, email `max-w-[600px]`, one-off layout heights).

No CSS transitions on hover (`transition`, `transition-colors`, `duration-*`, …). Hover states change instantly.

## Vocabulary
- **Island** — a standalone content panel, usually styled `rounded-2xl border border-ink-900/10 bg-white p-6`.
- **Rubric** — a recurring series of posts (not a single post); **rubric post** — one post it made.
- Workflow terms (node, step, edge, run, step run): see [WORKFLOWS.md](./docs/WORKFLOWS.md#vocabulary).

# Documentation Index

### [WORKFLOWS.md](./docs/WORKFLOWS.md)
Workflow graphs, the canvas editor, runs and step runs; prior art (n8n, ComfyUI, Zapier).

### [STRIPE.md](./docs/STRIPE.md)
Payments and billing via Stripe.

### [TELEGRAM.md](./docs/TELEGRAM.md)
Telegram bot: inbound media, webhooks, outbound messaging.

### [WHATSAPP.md](./docs/WHATSAPP.md)
WhatsApp Cloud API: inbound media, webhooks, outbound messaging.

### [LOGIN.md](./docs/LOGIN.md)
Authentication and session login.

### [DEPLOY.md](./docs/DEPLOY.md)
How the app is deployed and operated in production.

### [PROMPTS.md](./docs/PROMPTS.md)
LLM prompts: content prompts in workflow steps' transformations; service prompts are constants in code.

### [PRICE_BANDS.md](./docs/PRICE_BANDS.md)
How AI models get their £ / ££ / £££ price band: per-image and per-second cost estimates.

### [ICONS.md](./docs/ICONS.md)
Heroicons: `heroicon "name"` — no variant or size unless needed.

### [PRESET.md](./docs/PRESET.md)
Admin Studio under `/internal` with `?vertical=` (barbershops, language-schools): media bank + coded presets + Posts (Preview timeline default / Scenes filmstrip / Frames still versions, Ferrum stills, MP4). Guides: one per vertical; cover on `/:vertical`, promo at `/:vertical/guides/:slug` (`/:vertical/guides` 301s to the hub); Studio browse at `/internal/guides?vertical=` (read-only outline); curl `/:vertical/guides/:slug.md` for the full handbook without login; edit via rails runner / ActiveAdmin / agents.

### [GUIDE_SEARCH.md](./docs/GUIDE_SEARCH.md)
Public guide search (chapters + rules): OpenAI embeddings on SQLite `GuideSearchDocument`, Ruby cosine similarity, debounced suggestions + results page; `bin/rails guide_search:backfill` to (re)index.

### [ARTICLES.md](./docs/ARTICLES.md)
Studio articles (research markdown + attachments). Curl `/internal/articles.md?vertical=` and `/internal/articles/:slug.md?vertical=` without login.

### [POST_FRAMES.md](./docs/POST_FRAMES.md)
Agent procedure: curl a post's `.md`, GenerateImage per rule prompt, attach `PostFrame`s.

### [MCP.md](./docs/MCP.md)
Studio MCP at `https://rocketbox.plus/mcp` (Streamable HTTP + OAuth). Call `set_vertical` once per session; tools scope to that vertical (optional `vertical=` override). `run_ruby` evals Ruby in the live Rails process like Kamal `rails runner` — **full production side effects**, no dry-run; admin OAuth; audited in `mcp_ruby_runs`.

### [AUDIT.md](./docs/AUDIT.md)
Business audit product (`Product::AUDIT`): `User#product_intent`, `BusinessAudit` status machine, web quiz + WhatsApp dual intake (`BusinessAudit.sync_intake!`), M5 generation (`GenerateBusinessAudit` — one-shot rule pick, heuristic befores, per-example after jobs), ActiveAdmin + guide requests. Paywall / approve land in later milestones.

