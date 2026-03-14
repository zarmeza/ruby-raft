# frozen_string_literal: true

module RubyRaft
  # A randomized timer used by followers and candidates for leader elections.
  class Timer
    def initialize(min_timeout: 150, max_timeout: 300)
      @min = min_timeout
      @max = max_timeout
      reset!
    end

    # Picks a new randomized timeout deadline.
    def reset!
      # We use milliseconds. Time.now.to_f gives seconds.
      now_ms = Time.now.to_f * 1000
      random_jitter = rand(@min..@max)
      @deadline = now_ms + random_jitter
    end

    # True if the current time has passed the randomly computed deadline.
    def timed_out?
      (Time.now.to_f * 1000) >= @deadline
    end
  end
end
