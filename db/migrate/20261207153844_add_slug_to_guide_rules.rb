# frozen_string_literal: true

class AddSlugToGuideRules < ActiveRecord::Migration[8.1]
  class GuideRule < ActiveRecord::Base
  end

  def up
    add_column :guide_rules, :slug, :string
    GuideRule.reset_column_information

    GuideRule.order(:guide_id, :id).find_each do |rule|
      rule.update_columns(slug: unique_slug_for(rule))
    end

    change_column_null :guide_rules, :slug, false
    add_index :guide_rules, [ :guide_id, :slug ], unique: true
  end

  def down
    execute "DELETE FROM friendly_id_slugs WHERE sluggable_type = 'GuideRule'"
    remove_index :guide_rules, column: [ :guide_id, :slug ]
    remove_column :guide_rules, :slug
  end

  private

    def unique_slug_for(rule)
      base = rule.title.to_s.parameterize.presence || "rule"
      base = "rule-#{base}" if base.match?(/\A\d+\z/)
      slug = base
      suffix = 2

      while GuideRule.where(guide_id: rule.guide_id, slug: slug).where.not(id: rule.id).exists?
        slug = "#{base}-#{suffix}"
        suffix += 1
      end

      slug
    end
end
