# frozen_string_literal: true

require "rails_helper"
require "decidim/forms/test/factories"
require "decidim/surveys/test/factories"

describe Decidim::Overrides::Surveys::PublishedSurveyUserResponses do
  subject(:collection) { export_manifest.collection.call(component) }

  let(:export_manifest) do
    Decidim.find_component_manifest(:surveys).export_manifests.find { |manifest| manifest.name == :published_survey_user_responses }
  end
  let(:component) { create(:surveys_component) }

  def published_response_for(survey)
    question = create(:questionnaire_question, questionnaire: survey.questionnaire, survey_responses_published_at: Time.current)
    create(:response, questionnaire: survey.questionnaire, question:)
  end

  it "is included in open data" do
    expect(export_manifest.include_in_open_data?).to be(true)
  end

  context "when the component has no surveys" do
    it "returns no responses" do
      expect(collection).to be_empty
    end
  end

  context "when the component has several surveys" do
    let!(:first_response) { published_response_for(create(:survey, :published, component:)) }
    let!(:second_response) { published_response_for(create(:survey, :published, component:)) }

    it "returns the published responses of all of them" do
      expect(collection).to contain_exactly(first_response, second_response)
    end
  end

  context "when the survey is not published" do
    before { published_response_for(create(:survey, component:)) }

    it "is not exported" do
      expect(collection).to be_empty
    end
  end

  context "when a response belongs to a question that is not published" do
    let(:survey) { create(:survey, :published, component:) }
    let(:question) { create(:questionnaire_question, questionnaire: survey.questionnaire, survey_responses_published_at: nil) }

    before { create(:response, questionnaire: survey.questionnaire, question:) }

    it "is not exported" do
      expect(collection).to be_empty
    end
  end

  context "when the survey belongs to another component" do
    before { published_response_for(create(:survey, :published)) }

    it "is not exported" do
      expect(collection).to be_empty
    end
  end
end
