# frozen_string_literal: true

module Decidim
  module Overrides
    # Attaches the generated open data file without rewriting the whole
    # `open_data_files` collection.
    #
    # Decidim::OpenDataJob loads the organization with its attachments when it
    # starts and calls `organization.open_data_files.attach` when it finishes. For a
    # `has_many_attached`, `attach` reassigns the whole collection: it takes the
    # blobs currently in the database and looks for their attachments in the
    # association loaded at the beginning of the job. If another open data job
    # attached a file in the meantime, its attachment is not found there, a new one
    # is built for the same blob and the insert fails with
    # `PG::UniqueViolation` on `index_active_storage_attachments_uniqueness`.
    # The longer the job, the more likely: big exports (users, the full ZIP) fail at
    # the very end and are retried from scratch over and over.
    #
    # Here the file is uploaded as a new blob and a single attachment row is
    # inserted for it, and the previous versions of the same file are looked up in
    # the database at that moment to purge them.
    #
    # Fixed upstream in https://github.com/decidim/decidim/pull/18129, backported to
    # 0.32 in https://github.com/decidim/decidim/pull/18217, which serializes the
    # publication with a row lock on the organization. We keep this simpler version
    # because the open data files are generated one after another (see
    # lib/tasks/open_data.rake), so two jobs do not publish the same file at the
    # same time. Delete this override, its wiring in
    # config/initializers/decidim_overrides.rb and its checksum in
    # spec/lib/overrides_spec.rb once we use a decidim version with that PR.
    module OpenDataJob
      def perform(organization, resource = nil)
        path = nil
        organization = Decidim::Organization.find(organization&.id)

        filename = organization.open_data_file_path(resource)
        path = Rails.root.join("tmp", "#{SecureRandom.uuid}-#{filename}")

        Rails.logger.info "[OpenDataJob] Starting export for organization=#{organization.id} resource=#{resource.inspect}"

        exported_bytes = Decidim::OpenDataExporter.new(organization, path, resource).export

        raise "Export produced no data (0 bytes) for resource=#{resource.inspect}" unless exported_bytes.is_a?(Integer) && exported_bytes.positive?

        attachment = File.open(path, "rb") { |file| attach_open_data_file(organization, file, filename) }
        purge_previous_open_data_files(organization, filename, attachment)
      rescue StandardError => e
        Rails.logger.error "[OpenDataJob] Export failed for organization=#{organization&.id} resource=#{resource.inspect}: #{e.message}"
        raise
      ensure
        FileUtils.rm_f(path) if path.present?
      end

      private

      def attach_open_data_file(organization, file, filename)
        blob = ActiveStorage::Blob.create_and_upload!(io: file, filename:)
        organization.open_data_files_attachments.create!(blob:)
      end

      def purge_previous_open_data_files(organization, filename, attachment)
        organization.open_data_files_attachments
                    .joins(:blob)
                    .where(active_storage_blobs: { filename: })
                    .where.not(id: attachment.id)
                    .find_each(&:purge)
      end
    end
  end
end
