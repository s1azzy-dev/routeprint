module Admin
  class AirlinesController < BaseController
    include Pagy::Method

    def index
      authorize Airline, :index?, policy_class: AirlinePolicy
      scope = Airline.where(review_status: "pending", record_kind: "catalog")
        .includes(:country, :designators, submission: :submitted_country).order(created_at: :desc, id: :desc)
      pagination, records = pagy(:offset, scope, limit: 25)
      urls = pagination.urls_hash
      render inertia: "Admin/Airlines/Index", props: {
        navigation: admin_navigation(current: "airlines"), copy: t("admin.moderation"),
        rows: records.map { |record| AirlineReviewPresenter.new(record, admin_airline_path(record)).as_json },
        previous: urls[:prev], following: urls[:next]
      }
    end

    def update
      airline = Airline.find(params[:id])
      return failed unless AirlinePolicy.new(current_user, airline).update?

      input = { actor: current_user, airline: }
      result = if params[:decision] == "edit"
        fields = params.permit(:name, :code, :country_code, :operational_status).to_h.symbolize_keys
        CorrectAirline.call(input: input.merge(fields))
      else
        ReviewAirline.call(input: input.merge(decision: params[:decision], target_id: params[:target_id]))
      end
      return failed unless result.success?

      redirect_to admin_airlines_path, notice: t("admin.moderation.saved"), status: :see_other
    end

    private

    def failed
      redirect_to admin_airlines_path, alert: t("admin.moderation.invalid"), status: :see_other
    end
  end
end
