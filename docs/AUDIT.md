# Business audit

One-off **$20 USD** barbershop audit product (`Product::AUDIT`). SMM (`Product::SMM`) is paused as the primary GTM until ready.

## Models

- [`Product`](/app/models/product.rb) — code constants (`audit` / `smm`); public entry `Product::AUDIT_PATH` → `/barbershops/audit`.
- [`User#product_intent`](/app/models/user.rb) — what the owner is onboarding toward (default `audit`).
- [`BusinessAudit`](/app/models/business_audit.rb) — one open audit per user (`intake` → `awaiting_admin` → `generating` → `review` → `ready` → `unlocked`); barbershops-only `vertical_slug`. Timestamps: `submitted_at`, `inputs_ready_at`, `generating_started_at`, `approved_at`, `paid_at`. Free-form `wishes` / `notes`. Submit requires user **email + WhatsApp phone** (`ready_to_submit?` / `submit!`). Shared converge helper: `BusinessAudit.sync_intake!` (ensure open audit + submit when gates met).
- ActiveAdmin: [`business_audits`](/app/admin/business_audits.rb).

## Web intake (M2)

- Landing: [`GET /barbershops/audit`](/app/controllers/audits_controller.rb) — marketing page (vertical demos + sample guide examples).
- Quiz: [`/barbershops/audit/quiz/:step`](/app/controllers/audit_quizzes_controller.rb) — multi-step form writing `User` fields, `Link`s, inbox media (`exterior` / `interior` / `logo`), and `BusinessAudit#wishes`. Creates a signed-in draft user on first visit; `product_intent=audit`.
- Skippable steps (website, social, photos, wishes) show a **Skip** link beside **Continue** ([`_actions`](/app/views/audit_quizzes/_actions.html.erb)); business name stays required; contact has no Skip.
- Contact step requires email + **WhatsApp phone proof** (`START_<whatsapp_link_code>` QR / link — not typing a number). Marketing consent is **implied by submit** (“By clicking Get my guide…”, no checkbox / DB column). Submit → `awaiting_admin` (via `sync_intake!`) and leaves the session signed in for `/app`.

## WhatsApp path (M3)

- `/sign_up` (optional `?product_intent=audit` / `?vertical=barbershops`) seeds session intent; WA-created users default to `product_intent=audit` and get an open `BusinessAudit`.
- Cold WA text → [`ReplyWhatsappMessage`](/app/services/reply_whatsapp_message.rb) creates the user, ensures the audit, and lets [`RocketboxAgent`](/app/agents/rocketbox_agent.rb) collect profile (audit brief + instructions). Email is saved via [`SaveBusiness`](/app/tools/save_business.rb); when email + WhatsApp phone are both present, `sync_intake!` → `awaiting_admin`.
- Web → WA link: contact-step / `/app/whatsapp` `START_<code>` → [`WhatsappOnboarding.link!`](/app/services/whatsapp_onboarding.rb) attaches the phone to the same user/audit and submits when email is already set.
- Dual paths converge on **one** open `BusinessAudit` (no doubles).

## Guide rule dimensions

Canon [`GuideRule`](/app/models/guide_rule.rb) may carry optional `priority` / `money_cost` / `time_cost` (each 1–3 or blank). Audits read through the linked rule; blank dimensions are omitted from public guide / teaser / unlocked displays ([`_rule_dimensions`](/app/views/guides/_rule_dimensions.html.erb)). Edit in ActiveAdmin → Guide Rules or MCP `update_guide_rule`.

Not in this doc yet: admin enrich (M4), generation, Stripe Purchase unlock, teaser.
