# Business audit

One-off **$20 USD** barbershop audit product (`Product::AUDIT`). SMM (`Product::SMM`) is paused as the primary GTM until ready.

## Models

- [`Product`](/app/models/product.rb) — code constants (`audit` / `smm`); public entry `Product::AUDIT_PATH` → `/barbershops/audit`.
- [`User#product_intent`](/app/models/user.rb) — what the owner is onboarding toward (default `audit`).
- [`BusinessAudit`](/app/models/business_audit.rb) — one open audit per user (`intake` → `awaiting_admin` → `generating` → `review` → `ready` → `unlocked`); barbershops-only `vertical_slug`. Timestamps: `submitted_at`, `inputs_ready_at`, `generating_started_at`, `approved_at`, `paid_at`. Free-form `wishes` / `notes`. `generation_error` for admin-visible pipeline failures. Submit requires user **email + WhatsApp phone** (`ready_to_submit?` / `submit!`). Shared converge helper: `BusinessAudit.sync_intake!` (ensure open audit + submit when gates met).
- [`BusinessAuditRule`](/app/models/business_audit_rule.rb) — selected canon [`GuideRule`](/app/models/guide_rule.rb) (FK); `position`, `hidden` (M6).
- [`BusinessAuditExample`](/app/models/business_audit_example.rb) — before → `LibraryMedia` ref; after → Active Storage (`after_image`); per-example `after_error` so image failures stay isolated.
- ActiveAdmin: [`business_audits`](/app/admin/business_audits.rb) — queue/filter + deep-link into `/internal/guide_requests/:id?vertical=` (enrich happens there, not in AA forms); shows `generation_error` and selected rules.


## Customer surface (`/app/audit`)

- [`GET /app/audit`](/app/controllers/accounts/audits_controller.rb) — Business nav **Audit**. Preparing spinner until `ready` / `unlocked`; then teaser/full stubs (M7 fills content). No admin checklist chrome.

## Admin guide requests (`/internal`)

- [`GET /internal/guide_requests?vertical=`](/app/controllers/accounts/guide_requests_controller.rb) — vertical-scoped queue (never `?account=` in the nav sense).
- Show: image grids by folder (exterior / interior / logo / business-card / …) + editable form (business name, Instagram, Maps, website, wishes, notes). No “fill gaps” / enrich guidance copy.
- **Mark inputs ready** → `inputs_ready!` sets `inputs_ready_at`, status `generating`, clears `generation_error`, enqueues [`GenerateBusinessAuditJob`](/app/jobs/generate_business_audit_job.rb).
- New `submit!` emails every admin via [`BusinessAuditMailer`](/app/mailers/business_audit_mailer.rb) with a guide-request deep link.

## Generation (M5)

Pipeline after `inputs_ready!` ([`GenerateBusinessAudit`](/app/services/generate_business_audit.rb)):

1. **One** structured text LLM call ([`SelectBusinessAuditRules`](/app/services/select_business_audit_rules.rb)) — chapters + candidate rules (id/title/short body/derived tags) + compact intake summary → `{ chapter_id → rule_id }` (~1 rule per chapter). No multi-turn / tool loop; invalid picks fall back to the chapter’s first rule.
2. Create `BusinessAuditRule` rows; **heuristic befores** ([`SelectBusinessAuditBefore`](/app/services/select_business_audit_before.rb)) — folder/tag → rule, then vertical media bank. No second text call in v1.
3. Enqueue **one** [`GenerateBusinessAuditAfterJob`](/app/jobs/generate_business_audit_after_job.rb) per example ([`GenerateBusinessAuditAfter`](/app/services/generate_business_audit_after.rb) — `RubyLLM.paint` same-scene transform from before + rule prompt). Failures write `after_error` on the example only.
4. When every chapter has a selected rule with a before attached → status **`review`** (afters may still finish during review). Pipeline failure → stay `generating` + `generation_error` (guide-request page + ActiveAdmin).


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

Canon [`GuideRule`](/app/models/guide_rule.rb) may carry optional `priority` / `money_cost` / `time_cost` (each 1–3 or blank). Audits read through the linked rule; blank dimensions are omitted from public guide / teaser / unlocked displays. Priority renders under the title ([`_rule_dimensions`](/app/views/guides/_rule_dimensions.html.erb)); cost/time use the labeled supplementary panel ([`_rule_cost_time`](/app/views/guides/_rule_cost_time.html.erb)). Edit in ActiveAdmin → Guide Rules or MCP `update_guide_rule`.

Not in this doc yet: admin hide/approve (M6), Stripe Purchase unlock / teaser content (M7).

