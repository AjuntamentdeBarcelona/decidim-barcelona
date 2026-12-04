# frozen_string_literal: true

# Same files as `decidim:open_data:export`, but generated one after another in
# this process instead of enqueuing every export in Sidekiq at once. Running them
# concurrently in Sidekiq left it with ~3 GB retained after the export, while this
# process releases its memory when it exits.
namespace :decidim_barcelona do
  namespace :open_data do
    desc "Generates the open data files one after another in this process, without Sidekiq"
    task export: :environment do
      resource_names = (
        Decidim.open_data_manifests.select(&:include_in_open_data).map(&:name) +
        Decidim.component_manifests.flat_map(&:export_manifests).select(&:include_in_open_data?).map(&:name) +
        Decidim.participatory_space_manifests.flat_map(&:export_manifests).select(&:include_in_open_data?).map(&:name)
      ).uniq.map(&:to_s)

      Decidim::Organization.find_each do |organization|
        # nil generates the full ZIP, last so it does not delay the single files
        (resource_names + [nil]).each do |resource|
          started_at = Time.current
          Decidim::OpenDataJob.perform_now(organization, resource)
          Rails.logger.info "[open_data:export] #{resource || "ZIP"} done in #{(Time.current - started_at).round} s"
        rescue StandardError => e
          Rails.error.report(e, context: { organization: organization.id, resource: resource || "ZIP" })
        end
      end
    end
  end
end
