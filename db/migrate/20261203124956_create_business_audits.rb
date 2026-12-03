# frozen_string_literal: true

class CreateBusinessAudits < ActiveRecord::Migration[8.1]
  def change
    create_table :business_audits do |t|
      t.references :user, null: false, foreign_key: true
      t.string :vertical_slug, null: false, default: "barbershops"
      t.string :status, null: false, default: "intake"
      t.text :wishes
      t.text :notes
      t.datetime :submitted_at
      t.datetime :inputs_ready_at
      t.datetime :generating_started_at
      t.datetime :approved_at
      t.datetime :paid_at

      t.timestamps
    end

    add_index :business_audits, :status
    add_index :business_audits, :vertical_slug
    # At most one open (not unlocked) audit per user.
    add_index :business_audits, :user_id,
              unique: true,
              where: "status != 'unlocked'",
              name: "index_business_audits_open_per_user"
  end
end
