# frozen_string_literal: true

require "rails_helper"

# Custom (mail-hel01), also upstream #3628: each process gets a random
# identity in its locker name so forked/clustered workers never share a
# locker identity on the same host/PID namespace.
describe Postal do
  describe ".process_name" do
    it "includes a 16 hex character process identity" do
      expect(Postal.process_name).to match(/id:[0-9a-f]{16}\z/)
    end

    it "is stable within a process" do
      expect(Postal.process_name).to eq Postal.process_name
      expect(Postal.process_identity).to eq Postal.process_identity
    end
  end
end
