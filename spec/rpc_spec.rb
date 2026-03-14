require 'spec_helper'

RSpec.describe RubyRaft::RPC do
  describe RubyRaft::RPC::RequestVote do
    it 'initializes correctly' do
      req = described_class.new(term: 1, candidate_id: 2, last_log_index: 3, last_log_term: 4)
      expect(req.term).to eq(1)
      expect(req.candidate_id).to eq(2)
      expect(req.last_log_index).to eq(3)
      expect(req.last_log_term).to eq(4)
    end
  end

  describe RubyRaft::RPC::RequestVoteResult do
    it 'initializes correctly' do
      res = described_class.new(term: 2, vote_granted: true)
      expect(res.term).to eq(2)
      expect(res.vote_granted).to be(true)
    end
  end

  describe RubyRaft::RPC::AppendEntries do
    it 'initializes correctly' do
      req = described_class.new(term: 1, leader_id: 10, prev_log_index: 3, prev_log_term: 1, entries: [], leader_commit_index: 5)
      expect(req.term).to eq(1)
      expect(req.leader_id).to eq(10)
      expect(req.prev_log_index).to eq(3)
      expect(req.entries).to eq([])
      expect(req.leader_commit_index).to eq(5)
    end
  end

  describe RubyRaft::RPC::AppendEntriesResult do
    it 'initializes correctly' do
      res = described_class.new(term: 3, success: false)
      expect(res.term).to eq(3)
      expect(res.success).to be(false)
    end
  end
end
