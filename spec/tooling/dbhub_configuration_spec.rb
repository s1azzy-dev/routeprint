# frozen_string_literal: true

require "pathname"
require "yaml"

class DbhubConfiguration
end

RSpec.describe DbhubConfiguration do
  let(:root) { Pathname(__dir__).join("../..").expand_path }
  let(:overlay) { root.join("ops/dbhub/compose.yml").read }

  it "keeps local tools out of the default stack and image" do
    expect(root.join("ops/dbhub/launch").executable?).to be(true)
    services = YAML.safe_load(root.join("docker-compose.yml").read).fetch("services")
    expect(services.keys).to contain_exactly("db", "web", "jobs")
    expect(services.dig("db", "ports")).to eq([ "127.0.0.1:5433:5432" ])
    expect(root.join(".dockerignore").read).to include("/ops/dbhub", "/.codex")
    expect(root.join("Dockerfile").read).not_to include("dbhub")
  end

  it "isolates pinned non-root STDIO processes and mounts only private config" do
    config = YAML.safe_load(overlay)
    service = config.fetch("services").fetch("dbhub")
    expect(service.fetch("image")).to match(%r{\Abytebase/dbhub:2\.2\.0@sha256:[0-9a-f]{64}\z})
    expect(service).to include("read_only" => true, "cap_drop" => [ "ALL" ], "networks" => [ "inspection" ])
    expect(service.fetch("user")).not_to eq("0")
    expect(service.keys & %w[ports volumes environment privileged]).to be_empty
    expect(config.dig("networks", "inspection", "internal")).to be(true)
    expect(overlay + root.join(".codex/config.toml").read).not_to match(/production|postgres:\/\//i)
  end

  it "requires approval for operator actions and any general write" do
    config = root.join(".codex/config.toml").read
    expect(config.scan('default_tools_approval_mode = "prompt"').size).to eq(4)
    expect(config.scan(/tools\.apply_changes\]\s+approval_mode = "prompt"/).size).to eq(2)
    expect(root.join(".codex/rules/dbhub.rules").read).to include('"dbhub-setup"', 'decision="prompt"')
  end

  it "runs DBHub integration only for relevant pull requests and main pushes" do
    workflows = root.join(".github/workflows")
    expect(workflows.join("ci.yml").read).not_to include("make dbhub-verify")

    workflow = YAML.safe_load_file(workflows.join("dbhub.yml"), aliases: true)
    events = workflow.fetch("on")
    paths = events.fetch("pull_request").fetch("paths")
    expect(events.fetch("push")).to include("branches" => [ "main" ], "paths" => paths)
    expect(paths).to include("ops/dbhub/**", ".codex/config.toml", "docker-compose.yml", "db/migrate/**", "db/*structure.sql")
    expect(paths).not_to include("**")
    steps = workflow.dig("jobs", "local_database_access", "steps")
    expect(steps).to include(a_hash_including("run" => "make dbhub-verify"))
  end

  it "uses a DBHub read manifest and the bundled MCP transport" do
    manifest = root.join("ops/dbhub/reads.toml").read
    expect(manifest).to include('name = "execute_sql"', 'name = "explain_sql"', 'name = "airport_lookup"')
    expect(manifest).not_to match(/postgres:|password|\b(?:insert|update|delete)\b/i)
    expect(root.join("ops/dbhub/guard.cjs").read).to include("@modelcontextprotocol/server/stdio")
  end

  it "exposes only a typed preview and confirmed apply on both writers" do
    writers = root.join(".codex/config.toml").read.scan(/enabled_tools = \[("preview_changes".*)\]/).flatten
    expect(writers).to eq([ '"preview_changes","apply_changes"' ] * 2)
  end

  it "guards test writes during the Rails suite" do
    helper = root.join("spec/rails_helper.rb").read
    expect(helper).to include("pg_advisory_lock_shared(730041)")
    expect(root.join("ops/dbhub/policy.cjs").read).to include("pg_try_advisory_xact_lock(730041)")
  end
end
