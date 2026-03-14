require 'spec_helper'

RSpec.describe RubyRaft::Timer do
  it 'initializes properly with randomized jitter without throwing exceptions' do
    timer = described_class.new(min_timeout: 150, max_timeout: 300)
    expect(timer.timed_out?).to be(false)
  end

  it 'exceeds the deadline when given an extremely short timespan' do
    # Passing an unnaturally small window of ms for testing
    timer = described_class.new(min_timeout: 10, max_timeout: 20)
    expect(timer.timed_out?).to be(false)
    sleep 0.03 # wait > 20ms to naturally pass deadline
    expect(timer.timed_out?).to be(true)
  end

  it 'calculates deadline using real time internally and can reset properly' do
    timer = described_class.new(min_timeout: 10, max_timeout: 20)
    sleep 0.03
    expect(timer.timed_out?).to be(true)

    timer.reset!
    expect(timer.timed_out?).to be(false)
  end
end
