module Admin
  module Imports
    class FinalizationsController < BaseController
      def create
        catalog = params[:catalog]
        result = FinalizeRun.call(input: { admin: current_user, catalog:, run_id: params[:id], confirmed: params[:confirmed] })
        return head :not_found if result.failure? && result.failure[:code] == :run_not_found
        return head :bad_request if result.failure? && result.failure[:code] == :validation_error

        path = catalog == "airports" ? admin_imports_airports_path : admin_imports_countries_path
        if result.success?
          redirect_to path, notice: t("admin.imports.finalization.completed"), status: :see_other
        else
          redirect_to path, alert: t("admin.imports.finalization.#{result.failure.fetch(:code)}"), status: :see_other
        end
      end
    end
  end
end
