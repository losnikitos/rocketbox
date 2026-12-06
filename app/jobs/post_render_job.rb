# frozen_string_literal: true

require "open3"

# Renders one Studio Post to MP4: Ferrum stills/overlays/CTA + ffmpeg transitions.
# Overlay scenes play scripted sticker motion (confused → idea+card); hard-cut around them
# (fly-in/out replaces the old rule cross-fade). Between other shots: uploaded video or xfade.
class PostRenderJob < ApplicationJob
  queue_as :default

  # Default only; callers pass preset.hold_seconds (stills 1s, CTA 2s).
  HOLD = 1.0
  FADE = 0.5
  FPS = 30

  def perform(render)
    render.update!(status: :running, error: nil)
    Dir.mktmpdir("post-render") do |dir|
      file = assemble!(render, dir)
      render.file.attach(io: File.open(file), filename: render.filename, content_type: "video/mp4")
    end
    render.update!(status: :done)
  rescue => e
    render.update!(status: :failed, error: e.message)
    raise
  end

  private

    def assemble!(render, dir)
      post = render.post
      preset = post.preset
      scenes = post.scenes.select(&:renderable?)
      raise "no scenes to render" if scenes.empty?

      clips = []
      pngs = []
      scenes.each_with_index do |scene, i|
        clip = File.join(dir, format("clip-%02d.mp4", i))
        if preset.animated?(scene)
          animate_scene!(post, preset, scene, clip, dir:, index: i)
          pngs << nil
        else
          url = canvas_url(post, scene, animate: false)
          png = File.join(dir, format("scene-%02d.png", i))
          File.binwrite(png, Preset.screenshot(url, size: preset.size))
          still_to_mp4!(png, clip, size: preset.size, duration: preset.hold_seconds(scene))
          pngs << png
        end
        clips << clip
      end

      gap_videos = gap_video_paths(post, scenes, dir)
      stitch!(clips, pngs, scenes, preset, File.join(dir, "out.mp4"), size: preset.size, dir:, gap_videos:)
    end

    def canvas_url(post, scene, animate:)
      base_url = ENV.fetch("RENDER_BASE_URL") do
        Rails.env.production? ? "https://rocketbox.plus" : "http://localhost:#{ENV.fetch("PORT", 3003)}"
      end
      path = Rails.application.routes.url_helpers.canvas_post_path(
        post, vertical: post.vertical_slug, scene: scene.slug, animate:
      )
      "#{base_url.delete_suffix("/")}#{path}"
    end

    def animate_scene!(post, preset, scene, out, dir:, index:)
      duration = preset.hold_seconds(scene)
      url = canvas_url(post, scene, animate: true)
      frames = Preset.screenshot_timeline(url, size: preset.size, duration:, fps: FPS)
      list = File.join(dir, format("anim-%02d.txt", index))
      paths = frames.each_with_index.map do |png, n|
        path = File.join(dir, format("anim-%02d-%04d.png", index, n))
        File.binwrite(path, png)
        path
      end
      File.write(list, paths.map { |p| "file '#{p}'\nduration #{1.0 / FPS}" }.join("\n") + "\nfile '#{paths.last}'\n")
      w, h = preset.size
      ffmpeg!("-f", "concat", "-safe", "0", "-i", list,
        "-vf", "scale=#{w}:#{h}:force_original_aspect_ratio=increase,crop=#{w}:#{h},setsar=1,fps=#{FPS},format=yuv420p",
        "-c:v", "libx264", "-pix_fmt", "yuv420p", "-movflags", "+faststart", "-an", out)
      out
    end

    # Maps renderable-gap index → temp file path for an uploaded transition video.
    # Transition scene `transition-i` sits between overlay-i and frame-i in the strip;
    # that pair is renderable indices (1 + i*2) → (2 + i*2).
    def gap_video_paths(post, renderable, dir)
      paths = {}
      post.scenes.select(&:transition?).each do |scene|
        next unless scene.uploaded_video?

        i = scene.slug.delete_prefix("transition-").to_i
        gap = 1 + (i * 2)
        next if gap < 0 || gap >= renderable.size - 1

        path = File.join(dir, format("upload-%02d%s", i, File.extname(scene.video.video.filename.to_s).presence || ".mp4"))
        File.binwrite(path, scene.video.video.download)
        paths[gap] = path
      end
      paths
    end

    # Concat scene clips; between them insert uploaded video or PNG xfade, unless hard-cutting.
    def stitch!(clips, pngs, scenes, preset, out, size:, dir:, gap_videos:)
      if clips.one?
        FileUtils.cp(clips.first, out)
        return out
      end

      parts = []
      clips.each_with_index do |clip, i|
        parts << clip
        next if i == clips.size - 1

        if (video = gap_videos[i])
          gap = File.join(dir, format("gap-%02d.mp4", i))
          normalize_video!(video, gap, size:)
          parts << gap
        elsif preset.hard_cut_before?(scenes[i + 1]) || scenes[i].overlay?
          next
        elsif pngs[i] && pngs[i + 1]
          gap = File.join(dir, format("gap-%02d.mp4", i))
          xfade_clip!(pngs[i], pngs[i + 1], gap, size:, duration: preset.transition_fade_seconds)
          parts << gap
        end
      end

      concat!(parts, out)
      out
    end

    def still_to_mp4!(png, out, size:, duration: HOLD)
      w, h = size
      ffmpeg!("-loop", "1", "-t", duration.to_s, "-i", png,
        "-vf", "scale=#{w}:#{h}:force_original_aspect_ratio=increase,crop=#{w}:#{h},setsar=1,fps=#{FPS},format=yuv420p",
        "-c:v", "libx264", "-pix_fmt", "yuv420p", "-movflags", "+faststart", "-an", out)
      out
    end

    def xfade_clip!(from_png, to_png, out, size:, duration: FADE)
      w, h = size
      fade = duration.to_f
      scale = "scale=#{w}:#{h}:force_original_aspect_ratio=increase,crop=#{w}:#{h},setsar=1,fps=#{FPS},format=yuv420p"
      ffmpeg!("-loop", "1", "-t", fade.to_s, "-i", from_png,
        "-loop", "1", "-t", fade.to_s, "-i", to_png,
        "-filter_complex", "[0:v]#{scale}[a];[1:v]#{scale}[b];[a][b]xfade=transition=fade:duration=#{fade}:offset=0[vout]",
        "-map", "[vout]",
        "-c:v", "libx264", "-pix_fmt", "yuv420p", "-movflags", "+faststart", "-an", out)
      out
    end

    def normalize_video!(src, out, size:)
      w, h = size
      ffmpeg!("-i", src,
        "-vf", "scale=#{w}:#{h}:force_original_aspect_ratio=increase,crop=#{w}:#{h},setsar=1,fps=#{FPS},format=yuv420p",
        "-c:v", "libx264", "-pix_fmt", "yuv420p", "-movflags", "+faststart", "-an", out)
      out
    end

    def concat!(parts, out)
      list = "#{out}.txt"
      File.write(list, parts.map { |p| "file '#{p}'" }.join("\n"))
      ffmpeg!("-f", "concat", "-safe", "0", "-i", list, "-c", "copy", out)
      out
    end

    def ffmpeg!(*args)
      log, status = Open3.capture2e("ffmpeg", "-y", "-loglevel", "error", *args)
      raise "ffmpeg failed: #{log.lines.last(3).join.strip.presence || status}" unless status.success?
    end
end
