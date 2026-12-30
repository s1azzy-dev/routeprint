module Admin
  class AirlinePolicy < ApplicationPolicy
    def index?
      admin?
    end

    def update?
      admin? && record.pending_catalog?
    end
  end
end
