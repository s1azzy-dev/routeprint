module Imports
  module OurAirports
    # Limits mirror access to the matching public dataset.
    module SourceUrl
      def self.allowed?(uri, dataset)
        return false unless uri.is_a?(URI::HTTPS) && uri.port == 443 && !uri.userinfo

        %W[
          https://ourairports.com/data/#{dataset}.csv
          https://www.ourairports.com/data/#{dataset}.csv
          https://raw.githubusercontent.com/davidmegginson/ourairports-data/main/#{dataset}.csv
        ].include?(uri.to_s)
      end
    end
  end
end
