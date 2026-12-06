# frozen_string_literal: true

# Market vertical (barbershops, language-schools). Code constants — not a DB table.
# Shared slug vocabulary for public marketing hubs, Studio, guides, articles, posts, and media-bank folders.
class Vertical
  include ActiveModel::Model
  include ActiveModel::Attributes

  attribute :slug, :string
  attribute :name, :string
  attribute :guide_slug, :string
  attribute :emoji, :string

  # Demo / proof content for parked SMM hubs (`/internal/storybook/:vertical`) and audit landing demos.
  LANDINGS = {
    "barbershops" => {
      headline: "Post the cut while you’re still finishing the fade.",
      lede: "You send a photo from the chair. We turn it into a reel and put it on your socials so the next booking finds you.",
      demos: [
        { photo: "/barbershops/alan.jpg", video: "/barbershops/alan.mp4", caption: "Alan" },
        { photo: "/barbershops/bob.jpg", video: "/barbershops/bob.mp4", caption: "Bob" }
      ],
      account: {
        username: "fadehouse",
        display_name: "Fade House",
        bio: "Cuts · fades · same-day appointments",
        posts: 128,
        followers: "4.2K",
        following: 312,
        avatar: "/barbershops/account/avatar.jpg",
        grid: [
          { src: "/barbershops/account/01.jpg", reel: true },
          { src: "/barbershops/account/02.jpg", reel: true },
          { src: "/barbershops/account/03.jpg" },
          { src: "/barbershops/account/04.jpg", reel: true },
          { src: "/barbershops/account/05.jpg" },
          { src: "/barbershops/account/06.jpg", reel: true },
          { src: "/barbershops/account/07.jpg" },
          { src: "/barbershops/account/08.jpg", reel: true },
          { src: "/barbershops/account/09.jpg", reel: true }
        ]
      },
      maps: {
        name: "Fade House",
        category: "Barber shop",
        rating: "4.9",
        reviews: 186,
        travel: "7 min",
        status: "Open · Closes 19:00",
        collage: [
          { src: "/barbershops/account/01.jpg", reel: true },
          { src: "/barbershops/account/02.jpg" },
          { src: "/barbershops/account/03.jpg" }
        ],
        delivery_hours: [
          { day: "Mon–Fri", hours: "09:00–19:00" },
          { day: "Sat", hours: "10:00–18:00" },
          { day: "Sun", hours: "Closed" }
        ]
      },
      contact_card: {
        image: "/barbershops/contact-card.png",
        label: "Fade House"
      }
    },
    "language-schools" => {
      headline: "Show the lesson win without leaving the classroom.",
      lede: "Send a photo from class or a student milestone. We turn it into a reel and post it so the next enrolment finds you.",
      demos: []
    }
  }.freeze

  ALL = [
    new(slug: "barbershops", name: "Barbershops", guide_slug: "barbershop", emoji: "💈"),
    new(slug: "language-schools", name: "Language schools", guide_slug: "language-school", emoji: "📚")
  ].freeze

  DEFAULT_SLUG = "barbershops"
  SLUGS = ALL.map(&:slug).freeze
  SLUG_CONSTRAINT = Regexp.union(SLUGS).freeze

  class << self
    def all = ALL

    def find(slug)
      ALL.find { it.slug == slug.to_s } or raise ActiveRecord::RecordNotFound, "Unknown vertical #{slug.inspect}"
    end

    def find_by_slug(slug) = ALL.find { it.slug == slug.to_s }

    def find_by_guide_slug(guide_slug) = ALL.find { it.guide_slug == guide_slug.to_s }

    def default = find(DEFAULT_SLUG)

    def slugs = SLUGS

    def landing_for(slug) = LANDINGS.fetch(slug.to_s)
  end

  def to_param = slug
  def to_s = slug

  def label = name

  def landing = self.class.landing_for(slug)

  # Media bank subfolder under Folder.bank (created by data migration).
  def bank_folder
    Folder.bank.children.find_by!(slug:)
  end

  def bank_folder_ids
    folder = Folder.bank.children.find_by(slug:)
    folder ? folder.tree_ids : []
  end

  def as_json(*)
    { slug:, name:, guide_slug:, studio_url: "#{McpAuth.base_url}/internal?vertical=#{slug}" }
  end
end
