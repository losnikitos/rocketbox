# Pin npm packages by running ./bin/importmap

pin "application"
pin "@hotwired/turbo-rails", to: "turbo.min.js"
pin "@hotwired/stimulus", to: "stimulus.min.js"
pin "@hotwired/stimulus-loading", to: "stimulus-loading.js"
pin_all_from "app/javascript/controllers", under: "controllers"
pin "guide_promo/overlay_timeline" # Sole overlay motion source; Ferrum inlines via Preset::GuidePromo.ferrum_overlay_js
pin "guide_promo/star_burst_data" # Lottie JSON for idea-sticker star burst
pin "lottie-web", to: "lottie_light.js" # @5.12.2 light SVG player (ESM)
pin "three" # @0.170.0 (full three.module.min.js — jspm stub is unusable under importmap)
pin "swiper" # @12.2.0 (full +esm bundle — jspm stub is unusable under importmap)
pin "gsap" # @3.13.0 (full +esm bundle — jspm stub is unusable under importmap)
pin "@dagrejs/dagre", to: "@dagrejs--dagre.js" # @3.1.1
