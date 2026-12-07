# frozen_string_literal: true

# Rewrite bare #N / phrase (#N) rule citations into [text](rule:N) Markdown,
# and ensure every GuideRule has a FriendlyId slug (history rows for renames later).
class ConvertGuideRuleNumberCitationsToRuleLinks < ActiveRecord::Migration[8.1]
  def up
    Guide.find_each do |guide|
      guide.rules.find_each do |rule|
        ensure_slug!(rule)

        converted = GuideRuleLinks.convert_number_citations(rule.body)
        next if converted == rule.body.to_s

        # update_columns skips validations so a half-converted guide can finish;
        # unresolved targets are left as-is only if the cited number is missing.
        rule.update_columns(body: converted, updated_at: Time.current)
      end
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end

  private

    def ensure_slug!(rule)
      return if rule.slug.present?

      rule.slug = nil
      rule.save!(validate: false)
    end
end
