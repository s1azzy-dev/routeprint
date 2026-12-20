require "rails_helper"

[ Imports::OurAirports::Airports::Parser, Imports::OurAirports::Countries::Parser ].each do |parser|
  RSpec.describe parser do
    it "decodes binary storage as UTF-8 before JSON generation" do
      rows = described_class.call(StringIO.new("id,name\n1,Київ\n".b))
      expect(JSON.parse(JSON.generate(rows)).first.dig("raw_payload", "name")).to eq("Київ")
    end

    it "rejects malformed UTF-8" do
      expect { described_class.call(StringIO.new("id,name\n1,\xff\n".b)) }.to raise_error(CSV::MalformedCSVError)
    end
  end
end
