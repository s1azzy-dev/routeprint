module Admin
  class AirlineReviewPresenter
    def initialize(record, url)
      @record = record
      @url = url
    end

    def as_json(*)
      {
        id: record.id, url: @url, name: record.name, code: record.designators.first&.code,
        country: record.country&.code, status: record.operational_status,
        created: record.created_at.iso8601, submission: evidence, matches: matches
      }
    end

    private

    attr_reader :record

    def evidence
      submission = record.submission
      return unless submission

      {
        name: submission.submitted_name, code: submission.submitted_code,
        country: submission.submitted_country&.code, userId: submission.submitted_by_user_id,
        created: submission.created_at.iso8601
      }
    end

    def matches
      approved = Airline.where(review_status: "approved", record_kind: "catalog")
      shared = AirlineDesignator.where(code: record.designators.map(&:code)).select(:airline_id)
      approved.where(normalized_name: record.normalized_name).or(approved.where(id: shared))
        .includes(:country, :designators).order(:name, :id).limit(10).map do |target|
          { id: target.id, name: target.name, country: target.country&.code, codes: target.designators.map(&:code).sort }
        end
    end
  end
end
