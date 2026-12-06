# Pin npm packages by running ./bin/importmap

pin "application"
pin "@hotwired/turbo-rails", to: "turbo.min.js"
pin "@hotwired/stimulus", to: "stimulus.min.js"
pin "@hotwired/stimulus-loading", to: "stimulus-loading.js"
pin_all_from "app/javascript/controllers", under: "controllers"
pin "lottie-web", to: "https://cdn.jsdelivr.net/npm/lottie-web@5.12.2/build/player/esm/lottie_light.min.js"
pin "three" # @0.170.0 (full three.module.min.js — jspm stub is unusable under importmap)
pin "swiper" # @12.2.0 (full +esm bundle — jspm stub is unusable under importmap)
pin "gsap", to: "https://cdn.jsdelivr.net/npm/gsap@3.13.0/+esm"
pin "@dagrejs/dagre", to: "@dagrejs--dagre.js" # @3.1.1
