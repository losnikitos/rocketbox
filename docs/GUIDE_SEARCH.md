# Guide search

Customer-facing semantic search over public vertical guides: chapters and rules as searchable units, with typeahead suggestions while typing and a results page.

## Approach

Production and development stay on **SQLite** ([`config/database.yml`](/config/database.yml); see [DEPLOY.md](./DEPLOY.md)). Guide corpora are small (one published guide per vertical), so we store OpenAI embeddings as JSON on [`GuideSearchDocument`](/app/models/guide_search_document.rb) and rank with **Ruby cosine similarity** — no Elasticsearch, no Postgres/pgvector migration.

- Indexer: [`GuideSearch::Indexer`](/app/services/guide_search/indexer.rb) — builds embed text, calls `RubyLLM.embed` (`text-embedding-3-small` / OpenAI), upserts the document.
- Query: [`GuideSearch::Query`](/app/services/guide_search/query.rb) — embeds the query (Rails.cache, 15 minutes), scores documents, light keyword boost for title/snippet hits; falls back to keyword-only if embeddings are missing or the query embed fails.
- Refresh: [`GuideSearchable`](/app/models/concerns/guide_searchable.rb) on [`GuideChapter`](/app/models/guide_chapter.rb) / [`GuideRule`](/app/models/guide_rule.rb) enqueues [`EmbedGuideSearchDocumentJob`](/app/jobs/embed_guide_search_document_job.rb) when searchable fields change. Chapter title changes also re-queue that chapter’s rules.

## URLs

Scoped under `/:vertical/guides/:guide_slug`:

| Path | Role |
|------|------|
| `/search?q=` | HTML results ([`GuideSearchesController#show`](/app/controllers/guide_searches_controller.rb)) |
| `/search/suggestions?q=` | JSON suggestions (debounced typeahead) |

Search box: [`_search.html.erb`](/app/views/guides/_search.html.erb) + Stimulus [`guide_search_controller.js`](/app/javascript/controllers/guide_search_controller.js) on the guide promo page and chapter pages.

## Backfill

After deploy (or when content was edited outside the app), re-embed:

```bash
bin/rails guide_search:backfill
# or one guide:
GUIDE_ID=1 bin/rails guide_search:backfill
```

Production:

```bash
bin/kamal app exec --reuse "bin/rails guide_search:backfill"
```

Needs OpenAI credentials (`credentials` → `openai.api_key`, already wired in [`ruby_llm.rb`](/config/initializers/ruby_llm.rb)).
