# Business audit

One-off **$20 USD** barbershop audit product (`Product::AUDIT`). SMM (`Product::SMM`) is paused as the primary GTM until ready.

## Models

- [`Product`](/app/models/product.rb) — code constants (`audit` / `smm`).
- [`User#product_intent`](/app/models/user.rb) — what the owner is onboarding toward (default `audit`).
- [`BusinessAudit`](/app/models/business_audit.rb) — one open audit per user (`intake` → `awaiting_admin` → `generating` → `review` → `ready` → `unlocked`); barbershops-only `vertical_slug`. Timestamps: `submitted_at`, `inputs_ready_at`, `generating_started_at`, `approved_at`, `paid_at`. Free-form `wishes` / `notes`.
- ActiveAdmin: [`business_audits`](/app/admin/business_audits.rb).

Public entry path will be `/barbershops/audit` (landing + quiz later). Primary marketing CTAs already pass `product_intent=audit` into [`/sign_up`](/app/controllers/signups_controller.rb) (intent stored in session for the WhatsApp path).

Not in this doc yet: quiz UI, generation, Stripe Purchase unlock, teaser.
