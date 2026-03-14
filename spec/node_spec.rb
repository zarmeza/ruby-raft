# frozen_string_literal: true

require 'spec_helper'

RSpec.describe RubyRaft::Node do
  let(:node) { described_class.new(1) }
  
  # A simple mock network to isolate testing of the Node logic
  let(:mock_network) do
    double('NetworkSimulator', nodes: { 1 => node, 2 => double, 3 => double })
  end

  before do
    node.network = mock_network
  end

  describe '#initialize' do
    it 'starts as a follower with term 0' do
      expect(node.state).to eq(:follower)
      expect(node.current_term).to eq(0)
      expect(node.voted_for).to be_nil
    end
  end

  describe '#tick (Election triggering)' do
    it 'triggers an election and broadcasts RequestVote when timed out' do
      node.force_timeout!

      # Expect the stub to receive the broadcast when election starts
      expect(mock_network).to receive(:broadcast_rpc).with(
        1, # node_id
        an_instance_of(RubyRaft::RPC::RequestVote)
      ).and_return({}) # returning empty results to simulate no responses yet

      node.tick

      expect(node.state).to eq(:candidate)
      expect(node.current_term).to eq(1)
      expect(node.voted_for).to eq(1)
    end
    
    it 'becomes leader if it gets enough votes immediately' do
      node.force_timeout!
      
      # Returning a majority of positive votes!
      expect(mock_network).to receive(:broadcast_rpc).with(
        1,
        an_instance_of(RubyRaft::RPC::RequestVote)
      ).and_return({
        2 => RubyRaft::RPC::RequestVoteResult.new(term: 1, vote_granted: true),
        3 => RubyRaft::RPC::RequestVoteResult.new(term: 1, vote_granted: false)
      })

      # Also expect the leader to immediately broadcast heartbeats
      expect(mock_network).to receive(:broadcast_rpc).with(
        1,
        an_instance_of(RubyRaft::RPC::AppendEntries)
      ).and_return({})
      
      node.tick
      
      expect(node.state).to eq(:leader)
    end

    it 'sends heartbeats continuously as leader' do
      node.instance_variable_set(:@state, :leader)
      node.instance_variable_set(:@current_term, 1)
      node.instance_variable_set(:@last_heartbeat_time, 0) # Force immediate heartbeat
      
      expect(mock_network).to receive(:broadcast_rpc).with(
        1,
        an_instance_of(RubyRaft::RPC::AppendEntries)
      ).and_return({})

      node.tick
    end

    it 'remains candidate if it receives a minority of votes' do
      node.force_timeout!
      
      # Returning 0 outside votes (majority of 3 is 2 votes)
      expect(mock_network).to receive(:broadcast_rpc).and_return({
        2 => RubyRaft::RPC::RequestVoteResult.new(term: 1, vote_granted: false),
        3 => RubyRaft::RPC::RequestVoteResult.new(term: 1, vote_granted: false)
      })
      
      node.tick
      
      expect(node.state).to eq(:candidate)
    end
  end

  describe '#handle_rpc' do
    describe 'RequestVote' do
      it 'grants vote if term is higher and candidate log is up to date' do
        rpc = RubyRaft::RPC::RequestVote.new(term: 2, candidate_id: 2, last_log_index: 0, last_log_term: 0)
        
        result = node.handle_rpc(rpc)
        
        expect(result.vote_granted).to be(true)
        expect(node.state).to eq(:follower) # Updates state on higher term
        expect(node.voted_for).to eq(2)
        expect(node.current_term).to eq(2)
      end

      it 'rejects vote if term is lower' do
        node.instance_variable_set(:@current_term, 2)
        
        rpc = RubyRaft::RPC::RequestVote.new(term: 1, candidate_id: 2, last_log_index: 0, last_log_term: 0)
        result = node.handle_rpc(rpc)
        
        expect(result.vote_granted).to be(false)
        expect(node.voted_for).to be_nil
      end
    end

    describe 'AppendEntries' do
      it 'handles valid heartbeats and resets election timer' do
        rpc = RubyRaft::RPC::AppendEntries.new(term: 1, leader_id: 2, prev_log_index: 0, prev_log_term: 0, entries: [], leader_commit_index: 0)
        
        # force timeout to prove it resets
        node.force_timeout!
        expect(node.instance_variable_get(:@election_timer).timed_out?).to be(true)
        
        result = node.handle_rpc(rpc)
        
        expect(result.success).to be(true)
        expect(node.state).to eq(:follower)
        expect(node.current_term).to eq(1)
        expect(node.instance_variable_get(:@election_timer).timed_out?).to be(false) # Resets!
      end
      
      it 'rejects AppendEntries from an older term' do
        node.instance_variable_set(:@current_term, 2)
        
        rpc = RubyRaft::RPC::AppendEntries.new(term: 1, leader_id: 2, prev_log_index: 0, prev_log_term: 0, entries: [], leader_commit_index: 0)
        result = node.handle_rpc(rpc)
        
        expect(result.success).to be(false)
      end
    end
  end
end
