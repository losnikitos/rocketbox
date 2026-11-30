# frozen_string_literal: true

require "open3"

# Renders one Studio Post to MP4: Ferrum stills/overlays/CTA + ffmpeg transitions.
# Between consecutive shots: uploaded video when attached for that gap, else xfade.
class PostRenderJob < ApplicationJob
  queue_as :default

  HOLD = 2.0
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

      pngs = scenes.each_with_index.map do |scene, i|
        html = ApplicationController.render(
          template: "accounts/posts/canvas",
          layout: false,
          assigns: { post: post, preset: preset, scene: scene },
          locals: { data_url: true }
        )
        path = File.join(dir, format("scene-%02d.png", i))
        File.binwrite(path, Preset.screenshot(html, size: preset.size))
        path
      end

      gap_videos = gap_video_paths(post, scenes, dir)
      stitch!(pngs, File.join(dir, "out.mp4"), size: preset.size, dir:, gap_videos:)
    end

    # Maps renderable-gap index → temp file path for an uploaded transition video.
    # Transition scene `transition-i` sits between overlay-i and frame-i in the strip;
    # that pair is renderable indices (1 + i*2) → (2 + i*2).
    def gap_video_paths(post, renderable, dir)
      return {} unless post.uploaded_video_transition?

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

    # Hold each still; between them insert uploaded video or an xfade clip; concat.
    def stitch!(pngs, out, size:, dir:, gap_videos:)
      return still_to_mp4!(pngs.first, out, size:) if pngs.one?

      parts = []
      pngs.each_with_index do |png, i|
        hold = File.join(dir, format("hold-%02d.mp4", i))
        still_to_mp4!(png, hold, size:, duration: HOLD)
        parts << hold
        next if i == pngs.size - 1

        gap = File.join(dir, format("gap-%02d.mp4", i))
        if (video = gap_videos[i])
          normalize_video!(video, gap, size:)
        else
          xfade_clip!(png, pngs[i + 1], gap, size:)
        end
        parts << gap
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

    def xfade_clip!(from_png, to_png, out, size:)
      w, h = size
      scale = "scale=#{w}:#{h}:force_original_aspect_ratio=increase,crop=#{w}:#{h},setsar=1,fps=#{FPS},format=yuv420p"
      ffmpeg!("-loop", "1", "-t", FADE.to_s, "-i", from_png,
        "-loop", "1", "-t", FADE.to_s, "-i", to_png,
        "-filter_complex", "[0:v]#{scale}[a];[1:v]#{scale}[b];[a][b]xfade=transition=fade:duration=#{FADE}:offset=0[vout]",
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
