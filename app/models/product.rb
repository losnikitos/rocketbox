# frozen_string_literal: true

# First-class product keys: what a user is onboarding toward or has bought.
# Column on User (`product_intent`) for now — no products table until SMM returns.
class Product
  AUDIT = "audit"
  SMM = "smm"
  KEYS = [ AUDIT, SMM ].freeze

  # Public entry for the barbershop business audit (landing ships in a later milestone).
  AUDIT_PATH = "/barbershops/audit"

  class << self
    def keys = KEYS

    def audit?(key) = key.to_s == AUDIT

    def smm?(key) = key.to_s == SMM
  end
end
