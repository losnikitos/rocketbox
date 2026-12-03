# Articles

Studio research / reference articles at `/internal/articles?vertical=` (admin HTML). Each article has a **name**, **slug**, **vertical_slug**, **summary**, markdown **body**, optional **source URL**, image attachments, an optional **original** file (e.g. PDF), and **topic tags** ([ArticleTopic](/app/models/article_topic.rb)).

## Topics

HABTM topic tags (managed in ActiveAdmin → Studio → Article topics). Ops taxonomy: Booking software, Websites, Customer service, Hygiene & standards, Image rights, Catalogues, Trends. The index groups articles under each topic; untagged articles land in an Untagged section. Agents see the same grouping in `.md`. A data migration seeds topics from article slug patterns (idempotent — skips already-tagged articles).

## Agent Markdown

No login for `.md` (scoped by vertical):

- Index: `curl -sS "http://localhost:3003/internal/articles.md?vertical=barbershops"`
- One article: `curl -sS "http://localhost:3003/internal/articles/<slug>.md?vertical=barbershops"`

Production: `https://rocketbox.plus/internal/articles.md?vertical=barbershops`.

## UI

Index cards (grid) show name, summary, topics, and a cover when the body has a remote Markdown image (`http(s):` / `//…`) or an attached image — first usable body image wins (`blob:`, `data:`, and site-relative paths are skipped so Propshaft never 500s the index). Slugs stay out of the HTML UI (still in `.md` for agents). Show renders the body with `.rb-markdown` typography. Delete from index or show. Create / update / topic assign via console, ActiveAdmin topics, or import rake (no article edit form yet).

## Key files

- [article.rb](/app/models/article.rb)
- [article_topic.rb](/app/models/article_topic.rb)
- [articles_controller.rb](/app/controllers/accounts/articles_controller.rb)
- [index.html.erb](/app/views/accounts/articles/index.html.erb) / [_article_card.html.erb](/app/views/accounts/articles/_article_card.html.erb) / [show.html.erb](/app/views/accounts/articles/show.html.erb)
- [index.md.erb](/app/views/accounts/articles/index.md.erb) / [show.md.erb](/app/views/accounts/articles/show.md.erb)
- [application.css](/app/assets/tailwind/application.css) (`.rb-markdown`)
