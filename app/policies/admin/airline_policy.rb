module Admin
  class AirlinePolicy < ApplicationPolicy
    def index?
      admin?
    end

    def update?
      admin? && record.record_kind == "catalog" && record.review_status == "pending"
    end
  end
end
