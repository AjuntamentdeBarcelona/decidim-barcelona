# frozen_string_literal: true

require "rails_helper"

describe "rake decidim_barcelona:open_data:export" do
  let!(:organization) { create(:organization) }

  before do
    Rails.application.load_tasks unless Rake::Task.task_defined?("decidim_barcelona:open_data:export")
    Rake::Task["decidim_barcelona:open_data:export"].reenable
    allow(Decidim::OpenDataJob).to receive(:perform_now)
  end

  it "generates every resource and then the ZIP in this process" do
    Rake::Task["decidim_barcelona:open_data:export"].invoke

    expect(Decidim::OpenDataJob).to have_received(:perform_now).with(organization, "users").ordered
    expect(Decidim::OpenDataJob).to have_received(:perform_now).with(organization, "proposals").ordered
    expect(Decidim::OpenDataJob).to have_received(:perform_now).with(organization, nil).ordered
  end

  it "does not enqueue any job" do
    expect { Rake::Task["decidim_barcelona:open_data:export"].invoke }.not_to have_enqueued_job
  end

  it "keeps generating the other files when one fails" do
    allow(Decidim::OpenDataJob).to receive(:perform_now).with(organization, "users").and_raise(StandardError, "boom")
    allow(Rails.error).to receive(:report)

    Rake::Task["decidim_barcelona:open_data:export"].invoke

    expect(Rails.error).to have_received(:report).with(an_instance_of(StandardError), context: { organization: organization.id, resource: "users" })
    expect(Decidim::OpenDataJob).to have_received(:perform_now).with(organization, nil)
  end
end
