# frozen_string_literal: true

# Stored embedding for one public guide chapter or rule (SQLite JSON + Ruby cosine).
class GuideSearchDocument < ApplicationRecord
  KINDS = {
    "GuideChapter" => "chapter",
    "GuideRule" => "rule"
  }.freeze

  belongs_to :guide
  belongs_to :record, polymorphic: true

  validates :title, :snippet, :content_digest, :embedding, :embedding_model, :embedded_at, presence: true
  validates :record_type, inclusion: { in: KINDS.keys }

  scope :for_guide, ->(guide) { where(guide_id: guide.id) }

  def kind = KINDS.fetch(record_type)

  def vector
    Array(embedding).map(&:to_f)
  end

  def cosine_similarity(other)
    self.class.cosine_similarity(vector, other)
  end

  def self.cosine_similarity(a, b)
    return 0.0 if a.blank? || b.blank? || a.size != b.size

    dot = 0.0
    na = 0.0
    nb = 0.0
    a.each_with_index do |x, i|
      y = b[i].to_f
      xf = x.to_f
      dot += xf * y
      na += xf * xf
      nb += y * y
    end
    denom = Math.sqrt(na) * Math.sqrt(nb)
    denom.zero? ? 0.0 : dot / denom
  end
end
