module Admin
  module Imports
    class FinalizationsController < BaseController
      def create
        airports = params[:catalog] == "airports"
        settings = ApplicationConfig.config.imports
        source_key = airports ? settings.ourairports.source_key : settings.countries.source_key
        path = airports ? admin_imports_airports_path : admin_imports_countries_path
        run = ::Imports::Run.joins(:source).where(import_sources: { key: source_key }).find(params[:id])

        result = ::Imports::RecoverRun.call(input: { run_id: run.id }) if params[:confirmed].to_s == "true"
        if result&.success?
          audit(run, source_key, result.value!.fetch(:run).status)
          redirect_to path, notice: t("admin.imports.finalization.completed"), status: :see_other
        else
          code = result ? result.failure.fetch(:code) : :unconfirmed
          audit(run, source_key, code)
          redirect_to path, alert: t("admin.imports.finalization.#{code}"), status: :see_other
        end
      end

      private

      def audit(run, source_key, outcome)
        Rails.logger.info(
          "admin_import_finalization admin_id=#{current_user.id} run_id=#{run.id} " \
          "source=#{source_key} outcome=#{outcome} at=#{Time.current.iso8601}"
        )
      end
    end
  end
end
