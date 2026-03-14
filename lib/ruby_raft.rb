# frozen_string_literal: true

require_relative "ruby_raft/rpc"
require_relative "ruby_raft/log"
require_relative "ruby_raft/timer"
require_relative "ruby_raft/node"
require_relative "ruby_raft/network_simulator"

module RubyRaft
  VERSION = "0.1.0"

  class Error < StandardError; end
  
  # Your main entry point code goes here...
end
