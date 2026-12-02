# frozen_string_literal: true

require "rails_helper"

# Custom (mail-hel01) behaviour in Postal::MessageDB::Message:
#  * optional second DKIM signature under a platform-controlled domain
#  * bounce! adds the recipient to the suppression list
# Kept in a separate file so it does not collide with upstream's
# spec/lib/postal/message_db/message_spec.rb when rebased.
describe Postal::MessageDB::Message do
  let(:server) { create(:server) }
  let(:domain) { create(:domain, server: server, dkim_status: "OK") }
  let(:message) { MessageFactory.outgoing(server, domain: domain) }

  describe "#add_outgoing_headers platform DKIM signature" do
    let!(:platform_domain) { create(:domain, name: "platform.example.com", dkim_status: "OK") }

    context "when platform signing is enabled and the platform domain is OK" do
      before do
        allow(Postal::Config.postal).to receive(:use_platform_dkim_signature?).and_return(true)
        allow(Postal::Config.postal).to receive(:platform_dkim_domain).and_return("platform.example.com")
      end

      it "adds a second DKIM signature for the platform domain" do
        message.add_outgoing_headers
        signatures = message.raw_headers.scan(/DKIM-Signature:/)
        expect(signatures.size).to eq 2
        expect(message.raw_headers).to include("d=#{domain.name};")
        expect(message.raw_headers).to include("d=platform.example.com;")
      end
    end

    context "when platform signing is enabled but the platform domain is not DKIM OK" do
      before do
        platform_domain.update!(dkim_status: nil)
        allow(Postal::Config.postal).to receive(:use_platform_dkim_signature?).and_return(true)
        allow(Postal::Config.postal).to receive(:platform_dkim_domain).and_return("platform.example.com")
      end

      it "only adds the sending domain signature" do
        message.add_outgoing_headers
        expect(message.raw_headers.scan(/DKIM-Signature:/).size).to eq 1
      end
    end

    context "when platform signing is disabled" do
      before do
        allow(Postal::Config.postal).to receive(:use_platform_dkim_signature?).and_return(false)
      end

      it "only adds the sending domain signature" do
        message.add_outgoing_headers
        expect(message.raw_headers.scan(/DKIM-Signature:/).size).to eq 1
      end
    end
  end

  describe "#bounce!" do
    it "adds the recipient to the suppression list with reason bounced" do
      bounce_message = MessageFactory.incoming(server)
      allow(WebhookRequest).to receive(:trigger)
      message.bounce!(bounce_message)
      entry = server.message_db.suppression_list.get(:recipient, message.rcpt_to)
      expect(entry).to match hash_including(
        "address" => message.rcpt_to,
        "type" => "recipient",
        "reason" => "bounced"
      )
    end

    it "still creates a Bounced delivery" do
      bounce_message = MessageFactory.incoming(server)
      allow(WebhookRequest).to receive(:trigger)
      message.bounce!(bounce_message)
      expect(message.deliveries.last).to have_attributes(status: "Bounced")
    end
  end

  describe "platform DKIM config defaults" do
    it "defaults platform signing to off with no domain" do
      expect(Postal::Config.postal.use_platform_dkim_signature).to eq false
      expect(Postal::Config.postal.platform_dkim_domain).to be_nil
    end
  end
end
