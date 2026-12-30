# frozen_string_literal: true

require "yaml"

# Static boundaries that a running MCP session cannot enforce.
abort "DBHub launcher is not executable" unless File.executable?("ops/dbhub/launch")
services = YAML.safe_load(File.read("docker-compose.yml")).fetch("services")
abort "DBHub must be opt-in" if services.key?("dbhub")
ports = services.fetch("db").fetch("ports")
abort "Postgres must stay on loopback" unless ports.all? { |port| port.start_with?("127.0.0.1:") }
abort "Keep DBHub out of production" if File.read("Dockerfile").match?(/dbhub/i)
%w[/ops/dbhub /.codex].each do |path|
  abort "Exclude #{path} from the build context" unless File.readlines(".dockerignore", chomp: true).include?(path)
end

overlay = File.read("ops/dbhub/compose.yml")
service = YAML.safe_load(overlay).dig("services", "dbhub")
abort "Pin DBHub by digest" unless service.fetch("image").match?(%r{\Abytebase/dbhub:[^@]+@sha256:[0-9a-f]{64}\z})
abort "Unexpected DBHub inputs" unless (service.keys & %w[volumes environment env_file]).empty?

config = File.read(".codex/config.toml")
abort "DBHub must stay local" if (overlay + config).match?(%r{production|postgres://}i)
sections = config.scan(/^\[mcp_servers\.([^\]]+)\]\n(.*?)(?=^\[|\z)/m).to_h
%w[agent_dev_ro agent_test_ro agent_dev_rw agent_test_rw].each do |role|
  abort "Prompt by default for #{role}" unless sections.fetch(role).match?(/^default_tools_approval_mode\s*=\s*"prompt"$/)
  next unless role.end_with?("_rw")

  apply = sections.fetch("#{role}.tools.apply_changes")
  abort "Prompt before writes for #{role}" unless apply.match?(/^approval_mode\s*=\s*"prompt"$/)
end
rules = File.read(".codex/rules/dbhub.rules").scan(/prefix_rule\((.*?)\)/m).flatten
abort "DBHub setup requires approval" unless rules.any? { |rule| rule.include?('"dbhub-setup"') && rule.include?('decision="prompt"') }
