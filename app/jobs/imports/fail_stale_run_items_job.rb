module Imports
  class FailStaleRunItemsJob < ApplicationJob
    queue_as :imports

    def perform
      RunItem.stale.find_each do |item|
        FailStaleRunItem.call(input: { run_item_id: item.id }).value!
      end
    end
  end
end
