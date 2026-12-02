# frozen_string_literal: true

require "rails_helper"

describe Decidim::Overrides::OpenDataJob do
  let(:organization) { create(:organization) }
  let(:resource) { "users" }
  let(:filename) { organization.open_data_file_path(resource) }
  let(:other_filename) { organization.open_data_file_path("proposals") }
  let(:content) { "id\n1\n" }
  # Runs while the export is being generated, like another open data job finishing meanwhile
  let(:during_export) { -> {} }

  def attach_file(name, data = "old")
    Decidim::Organization.find(organization.id).open_data_files.attach(io: StringIO.new(data), filename: name)
  end

  def open_data_files(name)
    Decidim::Organization.find(organization.id).open_data_files.select { |file| file.blob.filename.to_s == name }
  end

  before do
    hook = during_export
    exported = content
    allow(Decidim::OpenDataExporter).to receive(:new) do |_organization, path, _resource|
      instance_double(Decidim::OpenDataExporter).tap do |exporter|
        allow(exporter).to receive(:export) do
          File.write(path, exported)
          hook.call
          exported.bytesize
        end
      end
    end
  end

  it "is prepended to Decidim::OpenDataJob" do
    expect(Decidim::OpenDataJob.ancestors).to include(described_class)
  end

  it "attaches the generated file" do
    Decidim::OpenDataJob.perform_now(organization, resource)

    files = open_data_files(filename)
    expect(files.size).to eq(1)
    expect(files.first.download).to eq(content)
  end

  it "purges the previous versions of the same file and keeps the other files" do
    attach_file(filename)
    attach_file(filename)
    attach_file(other_filename)

    Decidim::OpenDataJob.perform_now(organization, resource)

    expect(open_data_files(filename).map(&:download)).to eq([content])
    expect(open_data_files(other_filename).size).to eq(1)
  end

  context "when another open data file is attached while the export is running" do
    let(:during_export) { -> { attach_file(other_filename, "other") } }

    before { attach_file(filename) }

    it "attaches the file without conflicting with the new attachment" do
      expect { Decidim::OpenDataJob.perform_now(organization, resource) }.not_to raise_error

      expect(open_data_files(filename).map(&:download)).to eq([content])
      expect(open_data_files(other_filename).map(&:download)).to eq(["other"])
    end
  end

  context "when the export produces no data" do
    let(:content) { "" }

    it "raises and does not attach anything" do
      expect { Decidim::OpenDataJob.perform_now(organization, resource) }.to raise_error(/Export produced no data/)
      expect(open_data_files(filename)).to be_empty
    end
  end
end
