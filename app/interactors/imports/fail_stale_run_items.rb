module Imports
  # Checks expired items individually for abandoned work.
  #
  # @example Imports::FailStaleRunItems.call
  class FailStaleRunItems < ApplicationInteractor
    option :fail_stale_run_item, default: -> { Imports::FailStaleRunItem }

    def call
      RunItem.stale.select(:id).find_each do |run_item|
        yield fail_stale_run_item.call(input: { run_item_id: run_item.id })
      end

      Success()
    end
  end
end
