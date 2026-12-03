# frozen_string_literal: true

require "zip"

module Decidim
  module Overrides
    # Generates the open data files with memory usage independent of the amount of data.
    #
    # Decidim::OpenDataExporter builds every CSV as a single String (the core and
    # participatory space collections are even serialized as a whole into an array)
    # and the full ZIP in a StringIO before writing it to disk. With a big organization
    # the job grows until the worker runs out of memory and it is killed, so the files
    # are never generated.
    #
    # Here every CSV is generated with Decidim::Overrides::Exporters::StreamingCsv and
    # written straight to the target file, or to its entry of a ZIP file that is
    # written to disk as it is generated. The output (file names, CSV contents, README
    # and LICENSE) is the same as in Decidim::OpenDataExporter.
    #
    # Reported in https://github.com/decidim/decidim/issues/18252 and fixed upstream in
    # https://github.com/decidim/decidim/pull/18261. Delete this override, its wiring in
    # config/initializers/decidim_overrides.rb, app/lib/decidim/overrides/exporters/streaming_csv.rb,
    # their spec and their checksums in spec/lib/overrides_spec.rb once we use a decidim
    # version that includes that PR.
    module OpenDataExporter
      def export
        dirname = File.dirname(path)
        FileUtils.mkdir_p(dirname) unless File.directory?(dirname)

        if resource.nil?
          write_all_resources
        else
          File.open(path, "wb") { |file| csv_for_resource(resource).write_to(file) }
        end

        File.size(path)
      end

      private

      def write_all_resources
        Zip::OutputStream.open(path) do |zip|
          core_data_manifests.each { |manifest| write_entry(zip, manifest, csv_for_core(manifest)) }
          open_data_component_manifests.each { |manifest| write_entry(zip, manifest, csv_for_component(manifest)) }
          open_data_participatory_space_manifests.each { |manifest| write_entry(zip, manifest, csv_for_participatory_space(manifest)) }

          zip.put_next_entry("README.md")
          zip << readme
          zip.put_next_entry("LICENSE.md")
          zip << license
        end
      end

      def write_entry(zip, manifest, csv)
        zip.put_next_entry(format(Decidim::OpenDataExporter::FILE_NAME_PATTERN, { host: organization.host, entity: manifest.name }))
        csv.write_to(zip)
      end

      def csv_for_resource(resource)
        export_manifest = (core_data_manifests + open_data_component_manifests + open_data_participatory_space_manifests)
                          .find { |manifest| manifest.name == resource.to_sym }

        case export_manifest.respond_to?(:manifest) && export_manifest.manifest
        when Decidim::ComponentManifest
          csv_for_component(export_manifest)
        when Decidim::ParticipatorySpaceManifest
          csv_for_participatory_space(export_manifest)
        else
          csv_for_core(export_manifest)
        end
      end

      def csv_for_core(export_manifest)
        csv = Decidim::Overrides::Exporters::StreamingCsv.new(export_manifest.serializer)
        ActiveRecord::Base.uncached { csv.add(export_manifest.collection.call(organization)) }

        register_help_definition(:core, csv, export_manifest)
      end

      def csv_for_component(export_manifest)
        csv = Decidim::Overrides::Exporters::StreamingCsv.new(open_data_serializer_for(export_manifest))
        ActiveRecord::Base.uncached do
          components.where(manifest_name: export_manifest.manifest.name).unscope(:order).find_each do |component|
            csv.add(export_manifest.collection.call(component))
          end
        end

        register_help_definition(:components, csv, export_manifest)
      end

      def csv_for_participatory_space(export_manifest)
        csv = Decidim::Overrides::Exporters::StreamingCsv.new(open_data_serializer_for(export_manifest))
        ActiveRecord::Base.uncached do
          participatory_spaces.each do |participatory_space|
            next unless participatory_space.manifest.name == export_manifest.manifest.name

            csv.add(export_manifest.collection.call(participatory_space, nil))
          end
        end

        register_help_definition(:spaces, csv, export_manifest)
      end

      def open_data_serializer_for(export_manifest)
        export_manifest.open_data_serializer.nil? ? export_manifest.serializer : export_manifest.open_data_serializer
      end

      def register_help_definition(manifest_type, csv, export_manifest)
        get_help_definition(manifest_type, csv, export_manifest, csv.count) if csv.count.positive?
        csv
      end
    end
  end
end
