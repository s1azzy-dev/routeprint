# frozen_string_literal: true

module Admin
  module Imports
    class AirlinesController < BaseController
      include Pagy::Method

      PAGE_SIZE = 25

      def index
        pagy, runs = pagy(:offset, runs_scope, limit: PAGE_SIZE)
        render inertia: "Admin/Imports/Airlines/Index", props: index_props(pagy:, runs:)
      end

      def create
        result = ::Imports::Wikidata::Airlines::StartRun.call(input: { initiated_by_user_id: current_user.id })
        if result.success?
          redirect_to admin_imports_airlines_path, notice: t("admin.imports.airlines.flash.started"), status: :see_other
        else
          redirect_to admin_imports_airlines_path, alert: start_failure_message(result.failure.fetch(:code))
        end
      end

      private

      def runs_scope
        ::Imports::Run.joins(:source).where(import_sources: { key: source_keys }).includes(:source).order(created_at: :desc, id: :desc)
      end

      def source_keys
        [ ApplicationConfig.config.imports.wikidata_airlines.source_key ]
      end

      def index_props(pagy:, runs:)
        path = admin_imports_airlines_path
        Admin::ImportHistoryPresenter.new(catalog: :airlines, pagy:, runs:).as_json.merge(
          navigation: admin_navigation(current: "imports/airlines"),
          urls: { index: path, create: path }
        )
      end

      def start_failure_message(code)
        key = %i[source_not_found source_disabled run_already_active].include?(code) ? "start_unavailable" : "start_failed"
        t("admin.imports.airlines.flash.#{key}")
      end
    end
  end
end
