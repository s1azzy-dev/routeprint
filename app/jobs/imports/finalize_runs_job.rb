module Imports
  class FinalizeRunsJob < ApplicationJob
    queue_as :imports

    def perform
      Run.ready_to_finalize.find_each do |run|
        FinalizeRun.call(input: { run_id: run.id }).value!
      end
    end
  end
end
