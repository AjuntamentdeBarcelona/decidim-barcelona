# frozen_string_literal: true

require "rails_helper"
require "zip"

describe Decidim::Overrides::OpenDataExporter do
  subject(:exporter) { Decidim::OpenDataExporter.new(organization, path, resource) }

  let(:organization) { create(:organization) }
  let(:tmpdir) { Dir.mktmpdir }
  let(:path) { File.join(tmpdir, "open-data.#{resource.nil? ? "zip" : "csv"}") }
  let(:resource) { nil }

  let(:participatory_process) { create(:participatory_process, :published, organization:) }
  let(:proposals_components) { create_list(:proposal_component, 2, :published, participatory_space: participatory_process) }
  let(:proposals_manifest) { Decidim.find_component_manifest(:proposals).export_manifests.find { |manifest| manifest.name == :proposals } }
  let(:users_manifest) { Decidim.open_data_manifests.find { |manifest| manifest.name == :users } }

  # The CSV that Decidim::Exporters::CSV generates for the same records, loading them all in memory.
  def expected_csv(records, serializer)
    Decidim::Exporters::CSV.new(records, serializer).export.read
  end

  def expected_users_csv
    expected_csv(users_manifest.collection.call(organization).order(:id).to_a, users_manifest.serializer)
  end

  def expected_proposals_csv
    records = proposals_components.flat_map { |component| proposals_manifest.collection.call(component).order(:id).to_a }
    expected_csv(records, proposals_manifest.serializer)
  end

  before do
    create_list(:user, 3, :confirmed, organization:)
    create(:user, :confirmed, organization:, about: "=cmd", nickname: "formula_like")
    create(:user, organization:) # not confirmed, not exported
    proposals_components.each { |component| create_list(:proposal, 2, :published, component:) }

    # Several batches per collection
    stub_const("Decidim::Overrides::Exporters::StreamingCsv::BATCH_SIZE", 2)
  end

  after { FileUtils.rm_rf(tmpdir) }

  it "is prepended to Decidim::OpenDataExporter" do
    expect(Decidim::OpenDataExporter.ancestors).to include(described_class)
  end

  context "when exporting a core resource" do
    let(:resource) { "users" }

    it "writes the same CSV as Decidim::Exporters::CSV and returns its size" do
      expect(exporter.export).to eq(File.size(path))
      expect(File.read(path)).to eq(expected_users_csv)
    end

    it "loads the records in batches" do
      relation = users_manifest.collection.call(organization)
      allow(relation).to receive(:find_each).and_call_original

      csv = Decidim::Overrides::Exporters::StreamingCsv.new(users_manifest.serializer)
      csv.add(relation)

      expect(relation).to have_received(:find_each).with(batch_size: 2)
      expect(csv.count).to eq(relation.count)
    end
  end

  context "when exporting a component resource from several components" do
    let(:resource) { "proposals" }

    it "writes the same CSV as Decidim::Exporters::CSV" do
      exporter.export

      expect(File.read(path)).to eq(expected_proposals_csv)
    end
  end

  context "when exporting a participatory space resource" do
    let(:resource) { "participatory_processes" }

    it "writes one row per public participatory process" do
      participatory_process
      exporter.export

      rows = CSV.read(path, headers: true, col_sep: Decidim.default_csv_col_sep)
      expect(rows.map { |row| row["id"] }).to eq([participatory_process.id.to_s])
    end
  end

  context "when exporting all the resources" do
    let(:entries) do
      Zip::File.open(path) { |zip| zip.entries.to_h { |entry| [entry.name, entry.get_input_stream.read.force_encoding(Encoding::UTF_8)] } }
    end

    def entry_name(name)
      format(Decidim::OpenDataExporter::FILE_NAME_PATTERN, host: organization.host, entity: name)
    end

    it "writes a ZIP with every open data CSV, README and LICENSE" do
      expect(exporter.export).to eq(File.size(path))

      expect(entries.keys).to include(entry_name(:users), entry_name(:proposals), entry_name(:participatory_processes), "README.md", "LICENSE.md")
      expect(entries[entry_name(:users)]).to eq(expected_users_csv)
      expect(entries[entry_name(:proposals)]).to eq(expected_proposals_csv)
    end

    it "documents the number of exported records in the README" do
      exporter.export

      users_count = users_manifest.collection.call(organization).count
      expect(entries["README.md"]).to include("### users (#{users_count} resources)").and include("### proposals (4 resources)")
    end
  end

  describe Decidim::Overrides::Exporters::StreamingCsv do
    subject(:csv) { described_class.new(serializer) }

    let(:serializer) do
      Class.new(Decidim::Exporters::Serializer) do
        def serialize
          resource
        end
      end
    end

    it "writes the union of the headers of all the rows, keeping the CSV sanitization" do
      csv.add([{ id: 1, title: { ca: "Hola" } }]).add([{ id: 2, title: { ca: "Adeu", es: "-Adios" }, tags: %w(a b) }])
      io = StringIO.new
      csv.write_to(io)

      expect(io.string).to eq(expected_csv([{ id: 1, title: { ca: "Hola" } }, { id: 2, title: { ca: "Adeu", es: "-Adios" }, tags: %w(a b) }], serializer))
      expect(csv.headers_without_locales).to eq([:id, :title])
      expect(csv.count).to eq(2)
    end

    it "writes only the headers for an empty collection" do
      io = StringIO.new
      csv.add([]).write_to(io)

      expect(io.string).to eq("\n")
      expect(csv.count).to eq(0)
    end

    it "removes the spool file when a record cannot be serialized" do
      failing_serializer = Class.new(Decidim::Exporters::Serializer) do
        def serialize
          raise ArgumentError, "invalid record" if resource[:id] == 2

          resource
        end
      end
      csv = described_class.new(failing_serializer)
      spool_path = csv.instance_variable_get(:@spool).path

      expect { csv.add([{ id: 1 }, { id: 2 }]) }.to raise_error(ArgumentError, "invalid record")
      expect(File.exist?(spool_path)).to be(false)
    end
  end
end
