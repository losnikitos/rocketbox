# frozen_string_literal: true

# Append-only audit row for each MCP `run_ruby` call (who/when/code/outcome).
class McpRubyRun < ApplicationRecord
  STATUSES = %w[ok error timeout].freeze

  belongs_to :user

  validates :code, presence: true
  validates :status, inclusion: { in: STATUSES }

  # Append-only: no updates after insert.
  def readonly?
    persisted?
  end
end
