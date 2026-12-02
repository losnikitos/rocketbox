# frozen_string_literal: true

# Seed Studio vertical bank folders and stamp vertical_slug on existing Studio rows.
class SeedStudioVerticals < ActiveRecord::Migration[8.1]
  GUIDE_TO_VERTICAL = {
    "barbershop" => "barbershops",
    "language-school" => "language-schools"
  }.freeze

  def up
    bank = Folder.roots.find_or_create_by!(slug: "bank") { it.assign_attributes(name: "Bank", color: "slate", kind: "media") }

    Vertical.all.each do |vertical|
      bank.children.find_or_create_by!(slug: vertical.slug) do |folder|
        folder.name = vertical.name
        folder.color = "slate"
        folder.kind = "media"
      end
    end

    GUIDE_TO_VERTICAL.each do |guide_slug, vertical_slug|
      Guide.where(slug: guide_slug).update_all(vertical_slug:)
    end
    Guide.where(vertical_slug: nil).update_all(vertical_slug: Vertical::DEFAULT_SLUG)

    # Existing bank media (and anything still in the bank root) → barbershops.
    barbers = bank.children.find_by!(slug: "barbershops")
    LibraryMedia.where(folder_id: bank.id, user_id: nil).update_all(folder_id: barbers.id)

    Article.where(vertical_slug: nil).update_all(vertical_slug: Vertical::DEFAULT_SLUG)
    Post.where(vertical_slug: nil).update_all(vertical_slug: Vertical::DEFAULT_SLUG)
  end

  def down
    bank = Folder.roots.find_by(slug: "bank")
    return unless bank

    Vertical.all.each do |vertical|
      child = bank.children.find_by(slug: vertical.slug)
      next unless child

      LibraryMedia.where(folder_id: child.id).update_all(folder_id: bank.id)
      child.destroy!
    end

    Guide.update_all(vertical_slug: nil)
    Article.update_all(vertical_slug: nil)
    Post.update_all(vertical_slug: nil)
  end
end
