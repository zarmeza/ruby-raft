# frozen_string_literal: true

require_relative 'rpc'
require_relative 'log'
require_relative 'timer'

module RubyRaft
  class Node
    attr_reader :id, :state, :current_term, :voted_for, :log, :leader_id
    attr_accessor :network # Allows the network simulator to be hooked in
    
    STATES = %i[follower candidate leader].freeze

    def initialize(id)
      @id = id
      @state = :follower
      @current_term = 0
      @voted_for = nil
      @log = Log.new
      @leader_id = nil
      
      @election_timer = Timer.new(min_timeout: 150, max_timeout: 300)
      @heartbeat_interval = 50 # Send heartbeats every 50ms
      @last_heartbeat_time = 0
      
      @votes_received = 0
      
      @network = nil
    end

    def tick
      case @state
      when :follower, :candidate
        start_election if @election_timer.timed_out?
      when :leader
        send_heartbeats if time_for_heartbeat?
      end
    end

    def handle_rpc(rpc)
      case rpc
      when RPC::RequestVote
        handle_request_vote(rpc)
      when RPC::AppendEntries
        handle_append_entries(rpc)
      else
        raise ArgumentError, "Unknown RPC type: #{rpc.class}"
      end
    end

    # Explicit helper for testing our deterministic simulator
    def force_timeout!
      @election_timer.instance_variable_set(:@deadline, 0)
    end

    private

    def start_election
      @state = :candidate
      @current_term += 1
      @voted_for = @id
      @votes_received = 1
      @leader_id = nil
      @election_timer.reset!

      req = RPC::RequestVote.new(
        term: @current_term,
        candidate_id: @id,
        last_log_index: @log.last_index,
        last_log_term: @log.last_term
      )

      # Stop if we don't have a network configured yet
      return unless @network

      # The broadcast sends the message dynamically to all other nodes on the network
      results = @network.broadcast_rpc(@id, req)
      
      results.values.each do |res|
        if res.term > @current_term
          become_follower(res.term)
          return
        elsif res.vote_granted && @state == :candidate
          @votes_received += 1
        end
      end

      # Required majority: > network.nodes.size / 2
      if @state == :candidate && @votes_received > (@network.nodes.size / 2)
        become_leader
      end
    end

    def become_leader
      @state = :leader
      @leader_id = @id
      send_heartbeats # Immediately announce leadership
    end

    def time_for_heartbeat?
      (Time.now.to_f * 1000) - @last_heartbeat_time >= @heartbeat_interval
    end

    def send_heartbeats
      @last_heartbeat_time = Time.now.to_f * 1000

      req = RPC::AppendEntries.new(
        term: @current_term,
        leader_id: @id,
        prev_log_index: @log.last_index,
        prev_log_term: @log.last_term,
        entries: [], # Empty entries for heartbeat
        leader_commit_index: 0 # Simplified for now
      )

      return unless @network

      results = @network.broadcast_rpc(@id, req)
      
      results.values.each do |res|
        if res.term > @current_term
          become_follower(res.term)
          return
        end
      end
    end

    def handle_request_vote(rpc)
      if rpc.term > @current_term
        become_follower(rpc.term)
      end

      if rpc.term < @current_term
        return RPC::RequestVoteResult.new(term: @current_term, vote_granted: false)
      end

      # We can grant a vote if we haven't voted for anyone else (or voted for them already), 
      # and their log is at least as up to date as ours.
      if (@voted_for.nil? || @voted_for == rpc.candidate_id) && 
         log_up_to_date?(rpc.last_log_term, rpc.last_log_index)
        @voted_for = rpc.candidate_id
        @election_timer.reset! 
        return RPC::RequestVoteResult.new(term: @current_term, vote_granted: true)
      end

      RPC::RequestVoteResult.new(term: @current_term, vote_granted: false)
    end

    def handle_append_entries(rpc)
      if rpc.term > @current_term
        become_follower(rpc.term)
      end

      if rpc.term < @current_term
        return RPC::AppendEntriesResult.new(term: @current_term, success: false)
      end

      @leader_id = rpc.leader_id
      # Getting an AppendEntries from a valid leader resets our election timer
      @election_timer.reset!
      
      RPC::AppendEntriesResult.new(term: @current_term, success: true)
    end

    def become_follower(term)
      @state = :follower
      @current_term = term
      @voted_for = nil
      @leader_id = nil
      @election_timer.reset!
    end

    def log_up_to_date?(candidate_last_term, candidate_last_index)
      if candidate_last_term != @log.last_term
        candidate_last_term > @log.last_term
      else
        candidate_last_index >= @log.last_index
      end
    end
  end
end
