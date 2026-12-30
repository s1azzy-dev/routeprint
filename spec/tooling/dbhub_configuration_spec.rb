# frozen_string_literal: true

require "json"
require "pathname"
require "yaml"

module DbhubConfiguration
  def self.server_sections(config)
    config.scan(/^\[mcp_servers\.([^\]]+)\]\n(.*?)(?=^\[|\z)/m).to_h
  end
end

RSpec.describe DbhubConfiguration do
  let(:root) { Pathname(__dir__).join("../..").expand_path }
  let(:overlay) { root.join("ops/dbhub/compose.yml").read }

  it "keeps local tools out of the default stack and image" do
    expect(root.join("ops/dbhub/launch").executable?).to be(true)
    services = YAML.safe_load(root.join("docker-compose.yml").read).fetch("services")
    expect(services).not_to have_key("dbhub")
    expect(services.dig("db", "ports")).to eq([ "127.0.0.1:5433:5432" ])
    expect(root.join(".dockerignore").read).to include("/ops/dbhub", "/.codex")
    expect(root.join("Dockerfile").read).not_to include("dbhub")
  end

  it "isolates pinned non-root STDIO processes and mounts only private config" do
    config = YAML.safe_load(overlay)
    service = config.fetch("services").fetch("dbhub")
    expect(service.fetch("image")).to match(%r{\Abytebase/dbhub:[^@]+@sha256:[0-9a-f]{64}\z})
    expect(service).to include("read_only" => true, "cap_drop" => [ "ALL" ], "networks" => [ "inspection" ])
    expect(service.fetch("user")).to start_with("${DBHUB_UID:?}:")
    expect(service.keys & %w[ports volumes environment privileged]).to be_empty
    expect(config.dig("networks", "inspection", "internal")).to be(true)
    expect(overlay + root.join(".codex/config.toml").read).not_to match(/production|postgres:\/\//i)
  end

  it "requires operator approval for DBHub setup" do
    rules = root.join(".codex/rules/dbhub.rules").read.scan(/prefix_rule\((.*?)\)/m).flatten
    expect(rules.find { |rule| rule.include?('"dbhub-setup"') }).to include('decision="prompt"')
  end

  it "requires confirmation on each writer and defaults all four roles to prompting" do
    sections = described_class.server_sections(root.join(".codex/config.toml").read)
    %w[agent_dev_ro agent_test_ro agent_dev_rw agent_test_rw].each do |role|
      settings = sections.fetch(role)
      expect(settings).to match(/^default_tools_approval_mode\s*=\s*"prompt"$/)
      next unless role.end_with?("_rw")

      tools = JSON.parse(settings[/^enabled_tools\s*=\s*(.+)$/, 1])
      expect(tools).to contain_exactly("preview_changes", "apply_changes")
      expect(sections.fetch("#{role}.tools.apply_changes")).to match(/^approval_mode\s*=\s*"prompt"$/)
    end
  end
end
