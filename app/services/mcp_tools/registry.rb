# frozen_string_literal: true

module McpTools
  module Registry
    module_function

    def tools
      [
        RunRuby::Run,
        Verticals::List,
        Verticals::Get,
        Verticals::Set,
        Guides::List,
        Guides::Get,
        GuideChapters::List,
        GuideChapters::Get,
        GuideChapters::Create,
        GuideChapters::Update,
        GuideChapters::Delete,
        GuideRules::List,
        GuideRules::Get,
        GuideRules::Create,
        GuideRules::Update,
        GuideRules::Delete,
        GuideRuleExamples::List,
        GuideRuleExamples::Get,
        GuideRuleExamples::Create,
        GuideRuleExamples::Update,
        GuideRuleExamples::Delete,
        MediaBank::List,
        MediaBank::Get,
        MediaBank::Create,
        MediaBank::Update,
        MediaBank::Delete,
        Posts::List,
        Posts::Get,
        Posts::Create,
        Posts::Update,
        Posts::Delete,
        Scenes::List,
        Scenes::Get,
        Scenes::AttachFrame,
        Scenes::ListPresets
      ]
    end
  end
end
