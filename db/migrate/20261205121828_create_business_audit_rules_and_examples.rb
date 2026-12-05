# frozen_string_literal: true

class CreateBusinessAuditRulesAndExamples < ActiveRecord::Migration[8.1]
  def change
    add_column :business_audits, :generation_error, :text

    create_table :business_audit_rules do |t|
      t.references :business_audit, null: false, foreign_key: true
      t.references :guide_rule, null: false, foreign_key: true
      t.integer :position, null: false, default: 0
      t.boolean :hidden, null: false, default: false

      t.timestamps
    end

    add_index :business_audit_rules, [ :business_audit_id, :guide_rule_id ], unique: true,
              name: "index_business_audit_rules_on_audit_and_guide_rule"
    add_index :business_audit_rules, [ :business_audit_id, :position ]

    create_table :business_audit_examples do |t|
      t.references :business_audit_rule, null: false, foreign_key: true
      t.references :before_media, foreign_key: { to_table: :library_media }
      t.integer :position, null: false, default: 0
      t.boolean :hidden, null: false, default: false
      t.text :after_error

      t.timestamps
    end

    add_index :business_audit_examples, [ :business_audit_rule_id, :position ]
  end
end
