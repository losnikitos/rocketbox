# frozen_string_literal: true

# Topic tag on Studio articles — group the library index by these (e.g. Booking software).
class ArticleTopic < ApplicationRecord
  has_and_belongs_to_many :articles

  normalizes :name, with: ->(name) { name.strip }

  validates :name, presence: true, uniqueness: { case_sensitive: false }

  scope :ordered, -> { order(:name) }
end
