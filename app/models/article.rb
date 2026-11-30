# frozen_string_literal: true

# Studio research / reference article: markdown body, optional source URL and original file (e.g. PDF).
class Article < ApplicationRecord
  extend FriendlyId

  friendly_id :name, use: %i[finders slugged]

  has_many_attached :images
  has_one_attached :original

  validates :name, presence: true

  scope :ordered, -> { order(:name) }

  def to_param = slug
end
