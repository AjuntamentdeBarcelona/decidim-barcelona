# frozen_string_literal: true

Rails.application.config.to_prepare do
  Decidim::System::SystemChecksCell.include(Decidim::System::SystemChecksCellOverride)
  Decidim::System::BaseOrganizationForm.include(Decidim::System::BaseOrganizationFormOverride)
  Decidim::PaginateHelper.include(Decidim::PaginateHelperOverride)
  Decidim::Initiatives::Admin::Permissions.prepend(Decidim::Initiatives::Admin::PermissionsOverride)
  Decidim::Admin::Permissions.prepend(Decidim::Admin::PermissionsOverride)
  Decidim::SearchResourceFieldsMapper.prepend(Decidim::Overrides::SearchResourceFieldsMapper)
  Decidim::Initiatives::InitiativeMetadataGCell.include(Decidim::Initiatives::InitiativeMetadataGCellOverride)
  Decidim::Forms::UserResponsesSerializer.prepend(Decidim::Overrides::Forms::UserResponsesSerializer)
  Decidim::Initiative.include(Decidim::InitiativeOverride)
  Decidim::InitiativesVote.include(Decidim::InitiativesVoteOverride)
  Decidim::Initiatives::InitiativeForm.include(Decidim::Initiatives::InitiativeFormOverride)
  Decidim::Initiatives::Admin::InitiativeForm.include(Decidim::Initiatives::Admin::InitiativeFormOverride)
  Decidim::Initiatives::CreateInitiative.include(Decidim::Initiatives::CreateInitiativeOverride)
  Decidim::Initiatives::UpdateInitiative.include(Decidim::Initiatives::UpdateInitiativeOverride)
  Decidim::Initiatives::Admin::UpdateInitiative.include(Decidim::Initiatives::Admin::UpdateInitiativeOverride)
  Decidim::Initiatives::OpenDataInitiativeSerializer.include(Decidim::Initiatives::OpenDataInitiativeSerializerOverride)
  Decidim::Accountability::Result.include(Decidim::Accountability::ResultOverride)
  Decidim::Accountability::ResultsController.prepend(Decidim::Accountability::ResultsControllerOverride)
  Decidim::Accountability::Admin::ResultsController.include(Decidim::Accountability::Admin::ResultsControllerOverride)
  Decidim::Accountability::Admin::ResultForm.include(Decidim::Accountability::Admin::ResultFormOverride)
  Decidim::Accountability::Admin::CreateResult.include(Decidim::Accountability::Admin::CreateResultOverride)
  Decidim::Accountability::Admin::UpdateResult.include(Decidim::Accountability::Admin::UpdateResultOverride)
  Decidim::Meetings::Meeting.include(Decidim::Meetings::MeetingOverride)
  Decidim::Meetings::MeetingsController.include(Decidim::Meetings::MeetingsControllerOverride)
  Decidim::Meetings::OnlineMeetingCell.include(Decidim::Meetings::OnlineMeetingCellOverride)
  Decidim::Meetings::MeetingsHelper.include(Decidim::Meetings::MeetingsHelperOverride)
  Decidim::Meetings::JoinMeetingButtonCell.include(Decidim::Meetings::JoinMeetingButtonCellOverride)
  Decidim::ContentBlocks::HtmlCell.include(Decidim::ContentBlocks::HtmlCellOverride)
  Decidim::ContentBlocks::LastActivityCell.include(Decidim::ContentBlocks::LastActivityCellOverride)
  Decidim::ActivitiesCell.include(Decidim::ActivitiesCellOverride)
  Decidim::UserProfileCell.include(Decidim::UserProfileCellOverride)
  Decidim::OfficialAuthorPresenter.include(Decidim::OfficialAuthorPresenterOverride)
  Decidim::Proposals::ProposalPresenter.include(Decidim::Proposals::ProposalPresenterOverride)
  Decidim::Forms::QuestionnaireUserResponses.include(Decidim::Forms::QuestionnaireUserResponsesOverride)
  Decidim::Proposals::ApplicationHelper.include(Decidim::Proposals::ApplicationHelperOverride)
  Decidim::Assemblies::AssembliesController.include(Decidim::Assemblies::AssembliesControllerOverride)
  Decidim::Accountability::ApplicationHelper.include(Decidim::Accountability::ApplicationHelperOverride)
  Decidim::Exporters::InitiativeVotesPDF.prepend(Decidim::Overrides::Exporters::InitiativeVotesPdf)
  Decidim::Initiatives::ApplicationFormPDF.prepend(Decidim::Overrides::Initiatives::ApplicationFormPdf)
  Decidim::Verifications::AuthorizationsController.include(Decidim::Verifications::AuthorizationsControllerOverride)
  # Delete once we use a decidim version with https://github.com/decidim/decidim/pull/18381 (see app/packs/src/decidim/sw/sw.js)
  ActiveSupport.on_load(:action_view) { prepend Decidim::FlashHelperExtensionsOverride }
  # Delete once we use a decidim version with https://github.com/decidim/decidim/pull/18261
  Decidim::OpenDataExporter.prepend(Decidim::Overrides::OpenDataExporter)
  # Delete once we use a decidim version with https://github.com/decidim/decidim/pull/18217
  Decidim::OpenDataJob.prepend(Decidim::Overrides::OpenDataJob)
  # Delete once we use a decidim version with https://github.com/decidim/decidim/pull/18258
  Decidim.find_component_manifest(:surveys).export_manifests
         .find { |manifest| manifest.name == :published_survey_user_responses }
         .collection { |component| Decidim::Overrides::Surveys::PublishedSurveyUserResponses.for(component) }
end
