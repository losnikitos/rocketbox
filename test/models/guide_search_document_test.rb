# frozen_string_literal: true

require "test_helper"

class GuideSearchDocumentTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  test "cosine similarity is 1 for identical vectors" do
    assert_in_delta 1.0, GuideSearchDocument.cosine_similarity([ 1, 0, 0 ], [ 1, 0, 0 ]), 0.0001
  end

  test "cosine similarity is 0 for orthogonal vectors" do
    assert_in_delta 0.0, GuideSearchDocument.cosine_similarity([ 1, 0 ], [ 0, 1 ]), 0.0001
  end

  test "enqueue job when a rule body changes" do
    rule = guide_rules(:photograph)

    assert_enqueued_with(job: EmbedGuideSearchDocumentJob, args: [ "GuideRule", rule.id ]) do
      rule.update!(body: "#{rule.body}\nCapture the fade from the side.")
    end
  end
end
