SHELL := /bin/bash

# Host-side commands orchestrate Docker, git hooks, and project-local OpenSpec
# wrappers. Rails, Ruby, frontend runtime, test, lint, audit, and dependency
# freshness commands run inside the web container through APP.
COMPOSE := docker compose
APP := $(COMPOSE) run --rm web
AGENT_FRONTEND_FORMAT_ARGS := --check --log-level warn 'app/frontend/**/*.{ts,tsx,css}' vite.config.ts eslint.config.mjs package.json tsconfig.json components.json
AGENT_LOG_LIMIT ?= 20
AGENT_DOCKER_LOG_LINES ?= 200
AGENT_DOCKER_SERVICE ?= web

.PHONY: setup openspec-install openspec-update openspec-validate harness-check frontend-install frontend-format frontend-lint frontend-typecheck frontend-test frontend-build frontend-audit frontend-check frontend-verify frontend-outdated agent-state agent-search agent-diff-stat agent-diff-names agent-log agent-docker-logs agent-host-state agent-host-search agent-host-diff-stat agent-host-diff-names agent-host-log agent-host-docker-logs agent-frontend-format agent-frontend-format-fix agent-frontend-lint agent-frontend-typecheck agent-frontend-test agent-rubocop agent-rubocop-fix agent-ruby-test agent-rspec agent-test agent-verify-fast install-hooks up down logs shell bash bundle lint rubocop rubocop-check rubocop-fix rubocop-autocorrect ruby-test test security verify verify-fast ci migration doctor bundle-outdated outdated

setup: openspec-install
	$(COMPOSE) up --build -d

# Operator terminal on the host. Only the remote task reads credentials.
.PHONY: production-admin-create
production-admin-create:
	@test -t 0 && test -t 1 || { echo "An interactive terminal is required." >&2; exit 1; }
	@test -f config/deploy.yml || { echo "Configure the Kamal production target first." >&2; exit 1; }
	kamal app exec -i --reuse "bin/rails admin:create"

# Host OpenSpec wrapper targets.
.PHONY: openspec-generate

openspec-install:
	bin/npm ci

openspec-update:
	bin/openspec update --force --dry-run --json

openspec-generate:
	@set -e; stage_dir="$$(mktemp -d "$${TMPDIR:-/tmp}/routeprint-openspec.XXXXXX")"; \
	bin/openspec init "$$stage_dir" --tools agents --no-animation; \
	printf '\nUpstream skills for review: %s/.agents/skills\n' "$$stage_dir"

openspec-validate:
	bin/openspec validate --all --strict

harness-check:
	bin/check-agent-harness
	ruby ops/dbhub/check.rb

# Containerized frontend targets.
frontend-install:
	$(APP) bin/npm ci

frontend-format:
	$(APP) bin/npm run frontend:format

frontend-lint:
	$(APP) bin/npm run frontend:lint

frontend-typecheck:
	$(APP) bin/npm run frontend:typecheck

frontend-test:
	$(APP) bin/npm run frontend:test

frontend-build:
	$(APP) bin/npm run frontend:build

frontend-audit:
	$(APP) bin/npm run frontend:audit

frontend-check: frontend-format frontend-lint frontend-typecheck frontend-test frontend-build

frontend-verify:
	$(MAKE) frontend-check
	$(MAKE) frontend-audit

# Agent commands keep app/runtime work inside the web container where needed and
# keep routine workspace/tool feedback compact before it reaches the context.
agent-state: agent-host-state

agent-host-state:
	@printf 'Branch: '
	@git branch --show-current
	@printf 'Last commit: '
	@git log -1 --oneline
	@printf 'Working tree:\n'
	@git status -sb --untracked-files=all
	@printf 'Unstaged changes:\n'
	@git diff --name-status
	@printf 'Staged changes:\n'
	@git diff --cached --name-status

agent-search: agent-host-search

agent-host-search:
ifndef Q
	$(error Q is required, for example: make agent-host-search Q='render inertia' SCOPE='app spec')
endif
	rg -n "$(Q)" $(SCOPE)

agent-diff-stat: agent-host-diff-stat

agent-host-diff-stat:
	git diff --stat $(BASE)

agent-diff-names: agent-host-diff-names

agent-host-diff-names:
	git diff --name-status $(BASE)

agent-log: agent-host-log

agent-host-log:
	git log --oneline -$(AGENT_LOG_LIMIT)

agent-docker-logs: agent-host-docker-logs

agent-host-docker-logs:
	docker compose logs --tail=$(AGENT_DOCKER_LOG_LINES) $(AGENT_DOCKER_SERVICE)

agent-frontend-format:
	$(APP) bash -lc "PATH=/app/node_modules/.bin:$$PATH prettier $(AGENT_FRONTEND_FORMAT_ARGS)"

agent-frontend-format-fix:
ifndef FILES
	$(error FILES is required, for example: make agent-frontend-format-fix FILES='app/frontend/pages/Admin/Airports/Index.tsx')
endif
	$(APP) bash -lc "PATH=/app/node_modules/.bin:$$PATH prettier --write --log-level warn $(FILES)"

agent-frontend-lint:
	$(APP) bash -lc "PATH=/app/node_modules/.bin:$$PATH eslint . --quiet"

agent-frontend-typecheck:
	$(APP) bash -lc "PATH=/app/node_modules/.bin:$$PATH tsc --noEmit --pretty false"

agent-frontend-test:
	$(APP) bash -lc "PATH=/app/node_modules/.bin:$$PATH vitest run --coverage --reporter=minimal --passWithNoTests"

agent-rubocop:
	$(APP) env RUBOCOP_CACHE_ROOT=/app/tmp/rubocop bin/rubocop --format simple --config /app/.rubocop.yml

agent-rubocop-fix:
	$(APP) env RUBOCOP_CACHE_ROOT=/app/tmp/rubocop bin/rubocop -A --format simple --config /app/.rubocop.yml

.PHONY: test-assets e2e
test-assets:
	$(APP) bin/npm run frontend:build:test

e2e: test-assets
	$(MAKE) agent-rspec SPEC=spec/system

agent-ruby-test: test-assets
	$(APP) bash -lc "RAILS_ENV=test bin/rails db:prepare && ROUTEPRINT_SKIP_SIMPLECOV=1 RAILS_ENV=test bundle exec rspec"

agent-rspec:
	$(APP) bash -lc "RAILS_ENV=test bin/rails db:prepare && ROUTEPRINT_SKIP_SIMPLECOV=1 RAILS_ENV=test bundle exec rspec $(SPEC)"

agent-test: frontend-install
	$(APP) bash -lc "bin/npm run frontend:build:test && RAILS_ENV=test bin/rails db:prepare && ROUTEPRINT_SKIP_SIMPLECOV=1 RAILS_ENV=test bundle exec rspec"

agent-verify-fast: frontend-install
	$(MAKE) agent-frontend-format
	$(MAKE) agent-frontend-lint
	$(MAKE) agent-frontend-typecheck
	$(MAKE) agent-frontend-test
	$(MAKE) frontend-build
	$(MAKE) agent-rubocop
	$(MAKE) agent-ruby-test

# Host Git and Docker orchestration targets.
install-hooks:
	git config core.hooksPath .githooks

up:
	$(COMPOSE) up --build

down:
	$(COMPOSE) down

logs:
	$(COMPOSE) logs -f web

# Containerized app/runtime targets.
shell:
	$(APP) bin/rails console

bash:
	$(APP) bash

bundle:
	$(APP) bundle install

lint: rubocop-check

rubocop: rubocop-check

rubocop-autocorrect:
	$(MAKE) rubocop-fix

rubocop-check:
	$(APP) env RUBOCOP_CACHE_ROOT=/app/tmp/rubocop bin/rubocop --format simple --config /app/.rubocop.yml

rubocop-fix:
	$(APP) env RUBOCOP_CACHE_ROOT=/app/tmp/rubocop bin/rubocop -A --format simple --config /app/.rubocop.yml

ruby-test: test-assets
	$(APP) bash -lc "RAILS_ENV=test bin/rails db:prepare && RAILS_ENV=test bundle exec rspec && ruby bin/check-critical-coverage"

test: frontend-install
	$(APP) bash -lc "bin/npm run frontend:build:test && RAILS_ENV=test bin/rails db:prepare && RAILS_ENV=test bundle exec rspec && ruby bin/check-critical-coverage"

security:
	$(APP) bash -lc "bin/bundler-audit && bin/brakeman --quiet --no-pager --exit-on-warn --exit-on-error"

verify: openspec-validate verify-fast frontend-audit security

verify-fast: frontend-install frontend-check rubocop-check ruby-test

ci:
	$(APP) bin/ci

migration:
ifndef NAME
	$(error NAME is required, for example: make migration NAME=CreateUsers)
endif
	$(APP) bin/rails generate migration $(NAME)

doctor:
	@bin/node --version
	@bin/npm --version
	@bin/openspec --version
	@docker compose version
	@docker info --format '{{.ServerVersion}}'
	$(APP) bash -lc "ruby -v && bundle -v && bin/rails about"

bundle-outdated:
	$(APP) bundle outdated --strict

frontend-outdated:
	$(APP) bin/npm outdated

outdated:
	$(APP) bin/check-outdated

# Opt-in host orchestration.
.PHONY: dbhub-setup dbhub-doctor dbhub-sync dbhub-verify dbhub-rotate dbhub-disable dbhub-rebuild-dev

dbhub-setup:
	@python3 -IB ops/dbhub/control.py setup

dbhub-doctor:
	@python3 -IB ops/dbhub/control.py doctor

dbhub-sync:
	@python3 -IB ops/dbhub/control.py sync

dbhub-verify:
	@python3 -IB ops/dbhub/control.py verify

dbhub-rotate:
	@python3 -IB ops/dbhub/control.py rotate

dbhub-disable:
	@python3 -IB ops/dbhub/control.py disable

dbhub-rebuild-dev:
	@python3 -IB ops/dbhub/control.py rebuild-dev

.PHONY: country-boundaries
country-boundaries:
	$(APP) bash -ec 'mkdir -p tmp/catalog-check; \
	  for scale in 50m 10m; do curl -fsSL "https://raw.githubusercontent.com/nvkelso/natural-earth-vector/v5.1.2/geojson/ne_$${scale}_admin_0_map_units.geojson" -o tmp/catalog-check/$$scale.json; done; \
	  curl -fsSL https://raw.githubusercontent.com/davidmegginson/ourairports-data/main/countries.csv -o tmp/catalog-check/countries.csv; \
	  bundle exec ruby script/country_boundaries.rb tmp/catalog-check/50m.json tmp/catalog-check/10m.json tmp/catalog-check/countries.csv'
