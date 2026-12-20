module Imports
  # Negative bigint advisory keys reserve a separate space for import run IDs.
  module RunLock
    # Hold the same session through claim, processing and completion without
    # keeping a database transaction open during provider requests.
    def self.with_worker(run_id)
      key = -Integer(run_id)
      ApplicationRecord.connection_pool.with_connection do |connection|
        connection.execute("SELECT pg_advisory_lock_shared(#{key})")
        begin
          yield
        ensure
          connection.execute("SELECT pg_advisory_unlock_shared(#{key})")
        end
      end
    end

    # The exclusive lock lasts until the caller's transaction ends.
    def self.try_finalize(run_id)
      key = -Integer(run_id)
      ApplicationRecord.connection_pool.with_connection do |connection|
        connection.execute("SELECT 1 WHERE pg_try_advisory_xact_lock(#{key})").any?
      end
    end
  end
end
