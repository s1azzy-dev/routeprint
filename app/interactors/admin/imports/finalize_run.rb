module Admin
  module Imports
    # Checks the selected catalog and records the outcome of an admin closure.
    #
    # @example Admin::Imports::FinalizeRun.call(input: { admin:, catalog: "airports", run_id:, confirmed: true })
    # @param input [Hash] authenticated administrator, catalog, run ID and confirmation
    class FinalizeRun < ApplicationInteractor
      option :input
      option :recover_run, default: -> { ::Imports::RecoverRun }

      class ValidationContract < ApplicationContract
        params do
          required(:admin).filled(type?: User)
          required(:catalog).filled(:string, included_in?: %w[airports countries])
          required(:run_id).filled(:integer)
          optional(:confirmed).maybe(:bool)
        end
      end

      def call
        admin = input.fetch(:admin)
        catalog = input.fetch(:catalog)
        run_id = input.fetch(:run_id)
        confirmed = input[:confirmed].to_s == "true"
        return fail_with(code: :forbidden) unless admin.admin?

        run = yield find_run(catalog, run_id)
        result = confirmed ? recover_run.call(input: { run_id: run.id }) : fail_with(code: :unconfirmed)
        audit(admin, run, result)
        result
      end

      private

      def find_run(catalog, run_id)
        settings = ApplicationConfig.config.imports
        key = catalog == "airports" ? settings.ourairports.source_key : settings.countries.source_key
        run = ::Imports::Run.eager_load(:source).where(import_sources: { key: }).find_by(id: run_id)
        return Success(run) if run

        fail_with(code: :run_not_found)
      end

      def audit(admin, run, result)
        outcome = result.success? ? result.value!.fetch(:run).status : result.failure.fetch(:code)
        Rails.logger.info(
          "admin_import_finalization admin_id=#{admin.id} run_id=#{run.id} " \
          "source=#{run.source.key} outcome=#{outcome} at=#{Time.current.iso8601}"
        )
      end
    end
  end
end
