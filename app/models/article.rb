# frozen_string_literal: true

# Studio research / reference article: markdown body, optional source URL and original file (e.g. PDF).
class Article < ApplicationRecord
  extend FriendlyId

  friendly_id :name, use: %i[finders slugged]

  has_and_belongs_to_many :topics, class_name: "ArticleTopic"
  has_many_attached :images
  has_one_attached :original

  validates :name, presence: true
  validates :source_url, format: { with: %r{\Ahttps?://\S+\z}i, message: "must start with http:// or https://" },
    allow_blank: true

  normalizes :source_url, with: ->(url) { url&.strip.presence }

  scope :ordered, -> { order(:name) }

  def to_param = slug
end

