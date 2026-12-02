# frozen_string_literal: true

require "rails_helper"

# Custom (mail-hel01): retry backoff is (3.0 ** (attempts + 1)) * initial_period,
# replacing upstream (1.3 ** attempts) * initial_period. HasLocking is shared by
# QueuedMessage and WebhookRequest, so both inherit this curve.
RSpec.describe HasLocking do
  subject(:queued_message) { build(:queued_message) }

  describe "#calculate_retry_time" do
    it "uses the custom 3x exponential curve" do
      expect(queued_message.calculate_retry_time(0, 5.minutes)).to eq 15.minutes
      expect(queued_message.calculate_retry_time(1, 5.minutes)).to eq 45.minutes
      expect(queued_message.calculate_retry_time(2, 5.minutes)).to eq 135.minutes
      expect(queued_message.calculate_retry_time(3, 5.minutes)).to eq 405.minutes
    end

    it "caps the retry time so high attempt counts cannot overflow the datetime column" do
      expect(queued_message.calculate_retry_time(19, 5.minutes)).to eq 30.days
      expect(queued_message.calculate_retry_time(50, 5.minutes)).to eq 30.days
    end
  end

  describe "#retry_later" do
    it "schedules the retry using the custom curve and increments attempts" do
      message = create(:queued_message, attempts: 1, locked_at: Time.now, locked_by: "test")
      message.retry_later
      message.reload
      expect(message.attempts).to eq 2
      expect(message.locked_at).to be_nil
      expect(message.retry_after).to be_within(5.seconds).of(45.minutes.from_now)
    end
  end
end
