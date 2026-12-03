# Business audit

One-off **$20 USD** barbershop audit product (`Product::AUDIT`). SMM (`Product::SMM`) is paused as the primary GTM until ready.

## Models

- [`Product`](/app/models/product.rb) — code constants (`audit` / `smm`); public entry `Product::AUDIT_PATH` → `/barbershops/audit`.
- [`User#product_intent`](/app/models/user.rb) — what the owner is onboarding toward (default `audit`).
- [`BusinessAudit`](/app/models/business_audit.rb) — one open audit per user (`intake` → `awaiting_admin` → `generating` → `review` → `ready` → `unlocked`); barbershops-only `vertical_slug`. Timestamps: `submitted_at`, `inputs_ready_at`, `generating_started_at`, `approved_at`, `paid_at`. Free-form `wishes` / `notes`. Submit requires user **email + WhatsApp phone** (`ready_to_submit?` / `submit!`). Shared converge helper: `BusinessAudit.sync_intake!` (ensure open audit + submit when gates met).
- ActiveAdmin: [`business_audits`](/app/admin/business_audits.rb) — queue/filter + deep-link into `/internal/guide_requests/:id?vertical=` (enrich happens there, not in AA forms).

## Customer surface (`/app/audit`)

- [`GET /app/audit`](/app/controllers/accounts/audits_controller.rb) — Business nav **Audit**. Preparing spinner until `ready` / `unlocked`; then teaser/full stubs (M7 fills content). No admin checklist chrome.

## Admin guide requests (`/internal`)

- [`GET /internal/guide_requests?vertical=`](/app/controllers/accounts/guide_requests_controller.rb) — vertical-scoped queue (never `?account=` in the nav sense).
- Show: image grids by folder (exterior / interior / logo / business-card / …) + editable form (business name, Instagram, Maps, website, wishes, notes). No “fill gaps” / enrich guidance copy.
- **Mark inputs ready** → `inputs_ready!` sets `inputs_ready_at`, status `generating`, enqueues [`GenerateBusinessAuditJob`](/app/jobs/generate_business_audit_job.rb) (stub until M5).
- New `submit!` emails every admin via [`BusinessAuditMailer`](/app/mailers/business_audit_mailer.rb) with a guide-request deep link.

## Web intake (M2)

- Landing: [`GET /barbershops/audit`](/app/controllers/audits_controller.rb) — marketing page (vertical demos + sample guide examples).
- Quiz: [`/barbershops/audit/quiz/:step`](/app/controllers/audit_quizzes_controller.rb) — multi-step form writing `User` fields, `Link`s, inbox media (`exterior` / `interior` / `logo`), and `BusinessAudit#wishes`. Creates a signed-in draft user on first visit; `product_intent=audit`.
- Skippable steps (website, social, photos, wishes) show a **Skip** link beside **Continue** ([`_actions`](/app/views/audit_quizzes/_actions.html.erb)); business name stays required; email / OTP / phone steps have no Skip.
- After wishes: **email → email OTP → phone → WhatsApp OTP** ([`LoginChallenge`](/app/services/login_challenge.rb) + [`PhoneChallenge`](/app/services/phone_challenge.rb)). Phone OTP is a WhatsApp text code (no “Connect WhatsApp” QR). Final CTA **Get my guide** implies marketing consent (“By clicking Get my guide…”, no checkbox / DB column) and submits → `awaiting_admin` (via `sync_intake!`), session stays signed in for `/app`.

## WhatsApp path (M3)

- `/sign_up` (optional `?product_intent=audit` / `?vertical=barbershops`) seeds session intent; WA-created users default to `product_intent=audit` and get an open `BusinessAudit`.
- Cold WA text → [`ReplyWhatsappMessage`](/app/services/reply_whatsapp_message.rb) creates the user, ensures the audit, and lets [`RocketboxAgent`](/app/agents/rocketbox_agent.rb) collect profile (audit brief + instructions). Email is saved via [`SaveBusiness`](/app/tools/save_business.rb); when email + WhatsApp phone are both present, `sync_intake!` → `awaiting_admin`.
- Web quiz attaches WhatsApp via phone OTP on the quiz itself. Dashboard `/app/whatsapp` still uses `START_<code>` → [`WhatsappOnboarding.link!`](/app/services/whatsapp_onboarding.rb) for linking/reconnect; that path also submits when email is already set.
- Dual paths converge on **one** open `BusinessAudit` (no doubles).

## Guide rule dimensions

Canon [`GuideRule`](/app/models/guide_rule.rb) may carry optional `priority` / `money_cost` / `time_cost` (each 1–3 or blank). Audits read through the linked rule; blank dimensions are omitted from public guide / teaser / unlocked displays ([`_rule_dimensions`](/app/views/guides/_rule_dimensions.html.erb)). Edit in ActiveAdmin → Guide Rules or MCP `update_guide_rule`.

Not in this doc yet: generation (M5), admin hide/approve (M6), Stripe Purchase unlock / teaser content (M7).
