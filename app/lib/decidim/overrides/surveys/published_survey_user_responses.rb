# frozen_string_literal: true

module Decidim
  module Overrides
    module Surveys
      # Collection for the `published_survey_user_responses` open data export.
      #
      # Since Decidim 0.31 a surveys component can hold zero or many surveys, but the
      # export in decidim-surveys still expects exactly one: it raises when the
      # component has no survey (breaking the whole open data generation) and only
      # exports the first survey when it has several.
      module PublishedSurveyUserResponses
        def self.for(component)
          surveys = Decidim::Surveys::Survey.where(component:)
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
