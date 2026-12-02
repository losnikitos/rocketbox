# frozen_string_literal: true

# Studio market vertical (barbershops, language-schools). Code constants — not a DB table.
# Guides, articles, posts, and media-bank folders carry `vertical_slug`.
class Vertical
  include ActiveModel::Model
  include ActiveModel::Attributes

  attribute :slug, :string
  attribute :name, :string
  attribute :guide_slug, :string

  ALL = [
    new(slug: "barbershops", name: "Barbershops", guide_slug: "barbershop"),
    new(slug: "language-schools", name: "Language schools", guide_slug: "language-school")
  ].freeze

  DEFAULT_SLUG = "barbershops"
  SLUGS = ALL.map(&:slug).freeze

  class << self
    def all = ALL

    def find(slug)
      ALL.find { it.slug == slug.to_s } or raise ActiveRecord::RecordNotFound, "Unknown vertical #{slug.inspect}"
    end

    def find_by_slug(slug) = ALL.find { it.slug == slug.to_s }

    def find_by_guide_slug(guide_slug) = ALL.find { it.guide_slug == guide_slug.to_s }

    def default = find(DEFAULT_SLUG)

    def slugs = SLUGS
  end

  def to_param = slug
  def to_s = slug

  # Media bank subfolder under Folder.bank (created by data migration).
  def bank_folder
    Folder.bank.children.find_by!(slug:)
  end

  def bank_folder_ids
    folder = Folder.bank.children.find_by(slug:)
    folder ? folder.tree_ids : []
  end

  def as_json(*)
    { slug:, name:, guide_slug:, studio_url: "#{studio_base}/#{slug}" }
  end

  def studio_base
    "#{McpAuth.base_url}/studio"
  end
end
