# Business audit

One-off **$20 USD** barbershop audit product (`Product::AUDIT`). SMM (`Product::SMM`) is paused as the primary GTM until ready.

## Models

- [`Product`](/app/models/product.rb) — code constants (`audit` / `smm`); public entry `Product::AUDIT_PATH` → `/barbershops/audit`.
- [`User#product_intent`](/app/models/user.rb) — what the owner is onboarding toward (default `audit`).
- [`BusinessAudit`](/app/models/business_audit.rb) — one open audit per user (`intake` → `awaiting_admin` → `generating` → `review` → `ready` → `unlocked`); barbershops-only `vertical_slug`. Timestamps: `submitted_at`, `inputs_ready_at`, `generating_started_at`, `approved_at`, `paid_at`. Free-form `wishes` / `notes`. Submit requires user **email + WhatsApp phone** (`ready_to_submit?` / `submit!`).
- ActiveAdmin: [`business_audits`](/app/admin/business_audits.rb).

## Web intake (M2)

- Landing: [`GET /barbershops/audit`](/app/controllers/audits_controller.rb) — marketing page (vertical demos + sample guide examples).
- Quiz: [`/barbershops/audit/quiz/:step`](/app/controllers/audit_quizzes_controller.rb) — multi-step form writing `User` fields, `Link`s, inbox media (`exterior` / `interior` / `logo`), and `BusinessAudit#wishes`. Creates a signed-in draft user on first visit; `product_intent=audit`.
- Contact step requires email + phone; marketing consent is **copy-only** (checkbox, no DB column). Submit → `awaiting_admin` and leaves the session signed in for `/app`.
- WhatsApp dual path / ownership link: later (M3). `/sign_up?product_intent=audit` still seeds session intent for WA.

Not in this doc yet: generation, Stripe Purchase unlock, teaser.
