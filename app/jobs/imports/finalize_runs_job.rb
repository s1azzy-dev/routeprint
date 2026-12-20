module Imports
  class FinalizeRunsJob < ApplicationJob
    queue_as :imports

    def perform
      FinalizeRuns.call.value!
    end
  end
end
