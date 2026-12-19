module Admin
  module Imports
    class AirportsController < BaseController
      include Pagy::Method

      PAGE_SIZE = 25

      def index
        pagy, runs = pagy(:offset, runs_scope, limit: PAGE_SIZE)

        render inertia: "Admin/Imports/Airports/Index", props: index_props(pagy:, runs:)
      end

      def create
        result = ::Imports::OurAirports::StartRun.call(input: { initiated_by_user_id: current_user.id })

        if result.success?
          redirect_to admin_imports_airports_path, notice: t("admin.imports.airports.flash.started"), status: :see_other
        else
          redirect_to admin_imports_airports_path, alert: start_failure_message(result.failure.fetch(:code))
        end
      end

      private

      def runs_scope
        ::Imports::Run
          .joins(:source)
          .where(import_sources: { key: ApplicationConfig.config.imports.ourairports.source_key })
          .includes(:source)
          .order(created_at: :desc, id: :desc)
      end

      def index_props(pagy:, runs:)
        path = admin_imports_airports_path
        Admin::ImportHistoryPresenter.new(catalog: :airports, pagy:, runs:).as_json.merge(
          navigation: admin_navigation(current: "imports/airports"),
          urls: { index: path, create: path }
        )
      end

      def start_failure_message(code)
        key = case code
        when :run_already_active
          "start_already_active"
        when :source_not_found, :source_disabled
          "start_unavailable"
        else
          "start_failed"
        end

        t("admin.imports.airports.flash.#{key}")
      end
    end
  end
end
