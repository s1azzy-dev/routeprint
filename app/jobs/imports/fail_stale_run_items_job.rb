module Imports
  class FailStaleRunItemsJob < ApplicationJob
    queue_as :imports

    def perform
      FailStaleRunItems.call.value!
    end
  end
end
