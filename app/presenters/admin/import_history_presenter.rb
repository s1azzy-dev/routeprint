module Admin
  class ImportHistoryPresenter
    def initialize(catalog:, pagy:, runs:)
      @catalog = catalog
      @pagy = pagy
      @runs = runs
    end

    def as_json(*)
      urls = pagy.urls_hash
      {
        copy: copy,
        pagination: {
          currentPage: pagy.page, nextUrl: urls[:next], previousUrl: urls[:prev],
          totalCount: pagy.count, totalPages: pagy.last
        },
        runs: runs.map { |run| row(run) }
      }
    end

    private

    attr_reader :catalog, :pagy, :runs

    def row(run)
      deadline = run.finalizable_at
      {
        finalizeUrl: deadline && Rails.application.routes.url_helpers.admin_imports_finalize_path(catalog:, id: run.id),
        finalizeInMs: deadline ? [ ((deadline - Time.current) * 1000).ceil, 0 ].max : 0,
        id: run.id, sourceKey: run.source.key, mode: run.mode, status: run.status,
        parameters: parameters(run.params.to_h),
        totalCount: run.total_item_count, completedCount: run.completed_item_count,
        failedCount: run.failed_item_count, issueCount: run.issue_count,
        createdAt: run.created_at.iso8601, startedAt: run.started_at&.iso8601,
        finishedAt: run.finished_at&.iso8601
      }
    end

    def parameters(params)
      values = case catalog
      when :airports
        { sourceUrl: params["source_url"], parserVersion: params["parser_version"] }
      when :countries
        versions = params["parser_versions"]
        versions = {} unless versions.is_a?(Hash)
        {
          ourairportsSourceUrl: params["ourairports_source_url"], cldrRelease: params["cldr_release"],
          ourairportsParserVersion: versions["ourairports"], cldrParserVersion: versions["cldr"]
        }
      end
      values.select { |_, value| value.is_a?(String) }
    end

    def copy
      prefix = "admin.imports.#{catalog}"
      index = "#{prefix}.index"
      {
        title: I18n.t("#{index}.title"), heading: I18n.t("#{index}.heading"),
        description: I18n.t("#{index}.description"), toolbarLabel: I18n.t("admin.shell.toolbar_label"),
        finalization: I18n.t("admin.imports.finalization").slice(:action, :cancel, :description),
        actions: { start: I18n.t("#{prefix}.actions.start") },
        emptyTitle: I18n.t("#{index}.empty_title"), emptyDescription: I18n.t("#{index}.empty_description"),
        tableCaption: I18n.t("#{index}.table_caption"), columns: I18n.t("#{index}.columns"),
        statuses: I18n.t("#{prefix}.statuses"),
        progress: I18n.t("admin.imports.progress"), timestamps: I18n.t("admin.imports.timestamps"),
        pagination: I18n.t("#{index}.pagination").merge(
          summary: I18n.t("#{index}.pagination.summary", from: pagy.from, to: pagy.to, count: pagy.count)
        )
      }
    end
  end
end
