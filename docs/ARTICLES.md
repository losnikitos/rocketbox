# Articles

Studio research / reference articles at `/app/articles` (admin HTML). Each row has a **name**, **slug**, **summary**, markdown **body**, optional **source URL**, image attachments, and an optional **original** file (e.g. PDF).

## Agent Markdown

No login for `.md`:

- Index: `curl -sS http://localhost:3003/app/articles.md`
- One article: `curl -sS http://localhost:3003/app/articles/<slug>.md`

Production: `https://rocketbox.plus/app/articles.md`.

## UI

Index and show only — delete from either. Create / update via console or a later import rake (no edit form yet).

## Key files

- [article.rb](/app/models/article.rb)
- [articles_controller.rb](/app/controllers/accounts/articles_controller.rb)
- [index.html.erb](/app/views/accounts/articles/index.html.erb) / [show.html.erb](/app/views/accounts/articles/show.html.erb)
- [index.md.erb](/app/views/accounts/articles/index.md.erb) / [show.md.erb](/app/views/accounts/articles/show.md.erb)
