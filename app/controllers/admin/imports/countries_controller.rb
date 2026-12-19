# frozen_string_literal: true

module Admin
  module Imports
    class CountriesController < BaseController
      include Pagy::Method

      PAGE_SIZE = 25

      def index
        pagy, runs = pagy(:offset, runs_scope, limit: PAGE_SIZE)
        render inertia: "Admin/Imports/Countries/Index", props: index_props(pagy:, runs:)
      end

      def create
        result = ::Imports::Countries::StartRun.call(input: { initiated_by_user_id: current_user.id })
        if result.success?
          redirect_to admin_imports_countries_path, notice: t("admin.imports.countries.flash.started"), status: :see_other
        else
          redirect_to admin_imports_countries_path, alert: start_failure_message(result.failure.fetch(:code))
        end
      end

      private

      def runs_scope
        ::Imports::Run.joins(:source).where(import_sources: { key: source_keys }).includes(:source).order(created_at: :desc, id: :desc)
      end

      def source_keys
        [ ApplicationConfig.config.imports.countries.source_key ]
      end

      def index_props(pagy:, runs:)
        path = admin_imports_countries_path
        Admin::ImportHistoryPresenter.new(catalog: :countries, pagy:, runs:).as_json.merge(
          navigation: admin_navigation(current: "imports/countries"),
          urls: { index: path, create: path }
        )
      end

      def start_failure_message(code)
        key = code == :country_source_unavailable ? "start_unavailable" : "start_failed"
        t("admin.imports.countries.flash.#{key}")
      end
    end
  end
end
