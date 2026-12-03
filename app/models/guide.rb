# frozen_string_literal: true

class Guide < ApplicationRecord
  extend FriendlyId

  ACCESS = %w[free members].freeze
  # Cloth-cover palette for public vertical-hub / guide covers (and guide-promo CTA mini-cover).
  # Full Tailwind class strings so the compiler sees them (no dynamic class names).
  COVER_COLORS = {
    "teal" => { base: "bg-teal-800", gradient: "from-teal-800 via-teal-700 to-amber-800" },
    "indigo" => { base: "bg-indigo-900", gradient: "from-indigo-900 via-indigo-800 to-sky-700" },
    "rose" => { base: "bg-rose-800", gradient: "from-rose-800 via-rose-700 to-orange-700" },
    "violet" => { base: "bg-violet-900", gradient: "from-violet-900 via-violet-800 to-fuchsia-700" },
    "slate" => { base: "bg-slate-800", gradient: "from-slate-800 via-slate-700 to-cyan-700" }
  }.freeze

  friendly_id :title, use: %i[finders slugged]

  has_many :chapters, -> { order(:position) }, class_name: "GuideChapter", dependent: :destroy, inverse_of: :guide
  has_many :rules, -> { order(:number) }, class_name: "GuideRule", dependent: :destroy, inverse_of: :guide

  enum :cover_color, COVER_COLORS.keys.index_by(&:itself), validate: true

  validates :title, presence: true
  validates :access, inclusion: { in: ACCESS }
  validates :vertical_slug, inclusion: { in: Vertical::SLUGS }

  scope :published, -> { where(published: true) }
  scope :for_vertical, ->(slug) { where(vertical_slug: slug.to_s) }

  def vertical = Vertical.find(vertical_slug)

  def free? = access == "free"
  def members? = access == "members"

  # ponytail: always true until members gating ships — check Current.user / subscription here.
  def open? = true

  def first_chapter = chapters.first

  def access_label = free? ? "Free" : "Members"

  def cover_classes = COVER_COLORS.fetch(cover_color)
end
