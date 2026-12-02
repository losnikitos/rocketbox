# frozen_string_literal: true

class LibraryMedia < ApplicationRecord
  belongs_to :user, optional: true
  belongs_to :folder
  # The customer work it shows; media of one customer share a job.
  belongs_to :job, optional: true
  # A job left without media folds into the one its last media moved to.
  after_update if: :saved_change_to_job_id? do
    old = Job.find_by(id: job_id_before_last_save)
    next if old.nil? || old.library_media.exists?

    job&.increment!(:posts_count, old.posts_count)
    old.destroy!
  end
  has_and_belongs_to_many :tags
  before_validation(on: :create) { self.folder ||= Folder.inbox }
  # Rubric posts outlive their media, as history.
  has_many :rubric_posts, dependent: :nullify
  # Generated media outlive their source; only the input rows go.
  has_many :transformation_run_inputs, as: :item, dependent: :delete_all
  # Versions are the runs this media is the first input of, as in #original; other inputs only feed it.
  has_many :source_inputs, -> { where(position: 0) }, class_name: "TransformationRunInput", as: :item
  has_many :source_runs, through: :source_inputs, source: :transformation_run
  has_many :generated_media, through: :source_runs, source: :result, source_type: "LibraryMedia"
  # The run that made this media; it has a status and an error. Later step runs reusing it share it (see WorkflowRun).
  has_one :transformation_run, -> { order(:id) }, as: :result
  has_many :transformation_runs, as: :result, dependent: :destroy
  # Lands once it has its file, or moves folder with one. Declared before the attachment, whose own after_commit clears
  # attachment_changes. ponytail: a tag added later doesn't land it, so a tag-filtered start folder misses it.
  after_commit -> { AutorunWorkflowsJob.perform_later(self) },
    if: -> { file.attached? && (attachment_changes.key?("file") || saved_change_to_folder_id?) }, on: %i[create update]
  has_one_attached :file do |file|
    file.variant :thumb, resize_to_limit: [ 720, 720 ], preprocessed: :video?
    # Workflow cards and run rows, a few rem tall.
    file.variant :small, resize_to_limit: [ 256, 256 ]
  end
  # Media with every one of the tags `ids`; all media when there are none.
  scope :tagged_all, ->(ids) do
    ids.empty? ? all : where(id: LibraryMedia.unscoped.joins(:tags).where(tags: { id: ids }).group(:id).having("COUNT(*) = ?", ids.size).select(:id))
  end

  # Studio media bank under Folder.bank (all verticals) or one vertical's subfolder.
  scope :bank, -> { where(user_id: nil, folder_id: Folder.bank.tree_ids) }
  scope :bank_for, ->(vertical) {
    slug = vertical.respond_to?(:slug) ? vertical.slug : vertical.to_s
    where(user_id: nil, folder_id: Vertical.find(slug).bank_folder_ids)
  }

  # Media whose file is `type` ("image" or "video"); all media when nil.
  scope :of_type, ->(type) { type ? joins(file_attachment: :blob).where("active_storage_blobs.content_type LIKE ?", "#{type}/%") : all }

  # Idempotent bank import from a directory of images (+ optional manifest.json of shops).
  # Tags each file with barbershop, storefront, and the shop slug from the filename/manifest.
  def self.seed_bank_from!(dir, vertical_slug: Vertical::DEFAULT_SLUG)
    dir = Pathname(dir)
    bank = Vertical.find(vertical_slug).bank_folder
    base_tags = %w[barbershop storefront].map { Tag.find_or_create_by!(name: it) }
    shops = if (manifest = dir.join("manifest.json")).file?
      JSON.parse(manifest.read).index_by { it.fetch("slug") }
    else
      {}
    end

    dir.glob("*.{jpg,jpeg,png,webp}").sort.each do |path|
      source = "bank://#{path.basename}"
      media = find_by(user_id: nil, source_url: source) || new(kind: "photo", folder: bank, source_url: source)
      name = path.basename.to_s
      shop_slug = shops.keys.select { name.start_with?("#{it}-") }.max_by(&:length) || name.sub(/\.\w+$/, "").sub(/-\d+$/, "")
      tags = base_tags + [ Tag.find_or_create_by!(name: shop_slug.to_s.delete_prefix("#").downcase.tr(" ", "-")) ]
      media.tags = tags
      unless media.file.attached?
        media.file.attach(io: path.open, filename: name, content_type: Marcel::MimeType.for(extension: path.extname))
      end
      media.save!
    end
  end


  validates :kind, presence: true
  validate { errors.add(:folder, "must be a media folder") unless folder&.media? }
  validate { errors.add(:job, "belongs to another account") if job && job.user_id != user_id }
  validates :telegram_file_unique_id, uniqueness: true, allow_nil: true
  validates :whatsapp_media_id, uniqueness: true, allow_nil: true

  # Root folders: inbox gets everything the owner sends or uploads, photobank curated media; ready is where steps with no output folder land.
  def item_kind = :media

  def ready? = folder == Folder.ready

  # The media this one is ultimately a version of. A relocating step (Sort) uses this media as its own result — stop there.
  def original
    source = transformation_run&.source_media&.first
    return self if source.nil? || source == self

    source.original
  end

  # This media and every version made from it, each followed by its own versions.
  # A Sort (or other relocating / forwarding step) uses this media as its own result, so skip anything already seen.
  # ponytail: one query per node; fine for shallow trees, switch to a recursive CTE if chains get long
  def lineage(seen = {})
    return [] if seen[id]

    seen[id] = true
    [ self, *generated_media.with_attached_file.includes(:transformation_run).order(:created_at).flat_map { it.lineage(seen) } ]
  end

  def story_image?
    return false unless file.attached?

    file.content_type.to_s.start_with?("image/") || kind.in?(%w[photo sticker])
  end

  def video?
    return false if !file.attached? || story_image?

    file.content_type.to_s.start_with?("video/") || kind.in?(%w[video video_note animation])
  end

  # Call on an association (user.library_media.import_url!) so the lookup and the new record are scoped to that user.
  def self.import_url!(url)
    find_by(source_url: url) || begin
      io = RemoteFile.fetch(url)
      kind = kind_for(io.content_type)
      raise RemoteFile::Error, "#{io.content_type} is not a photo or video." unless kind.in?(%w[photo video])

      create!(kind: kind, source_url: url, file: { io: io, filename: RemoteFile.filename(url), content_type: io.content_type })
    end
  end

  def self.kind_for(content_type)
    case content_type.to_s
    when /\Aimage\// then "photo"
    when /\Avideo\// then "video"
    when /\Aaudio\// then "audio"
    else "document"
    end
  end

  # Only Safari renders HEIC, and other browsers upload it without a MIME type.
  def self.heic_as_jpeg(file)
    ActionDispatch::Http::UploadedFile.new(
      tempfile: ImageProcessing::Vips.source(file.tempfile).convert("jpg").call,
      filename: "#{File.basename(file.original_filename, ".*")}.jpg",
      type: "image/jpeg"
    )
  rescue Vips::Error
    nil
  end
end
