# frozen_string_literal: true

module Decidim
  module Overrides
    module Surveys
      # Collection for the `published_survey_user_responses` open data export.
      #
      # Since Decidim 0.31 a surveys component can hold zero or many surveys, but the
      # export in decidim-surveys still expects exactly one: it raises when the
      # component has no survey (breaking the whole open data generation) and only
      # exports the first survey when it has several. Only published surveys are
      # exported, as it is done for proposals and meetings.
      #
      # Reported in https://github.com/decidim/decidim/issues/18251 and fixed upstream in
      # https://github.com/decidim/decidim/pull/18258. Delete this override, its wiring in
      # config/initializers/decidim_overrides.rb, its spec and its checksum in
      # spec/lib/overrides_spec.rb once we use a decidim version that includes that PR.
      module PublishedSurveyUserResponses
        def self.for(component)
          surveys = Decidim::Surveys::Survey.published.where(component:)
          questionnaires = Decidim::Forms::Questionnaire.where(questionnaire_for_type: Decidim::Surveys::Survey.name, questionnaire_for_id: surveys.select(:id))

          Decidim::Forms::Response
            .joins(:question)
            .where(questionnaire: questionnaires)
            .where.not(decidim_forms_questions: { question_type: %w(separator title_and_description) })
            .where.not(decidim_forms_questions: { survey_responses_published_at: nil })
            .includes(:question, :choices, :user)
        end
      end
    end
  end
end
