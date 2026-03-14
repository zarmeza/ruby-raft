# frozen_string_literal: true

module RubyRaft
  module RPC
    # Invoked by candidates to gather votes.
    class RequestVote
      attr_reader :term, :candidate_id, :last_log_index, :last_log_term

      def initialize(term:, candidate_id:, last_log_index:, last_log_term:)
        @term = term
        @candidate_id = candidate_id
        @last_log_index = last_log_index
        @last_log_term = last_log_term
      end
    end

    class RequestVoteResult
      attr_reader :term, :vote_granted

      def initialize(term:, vote_granted:)
        @term = term
        @vote_granted = vote_granted
      end
    end

    # Invoked by leader to replicate log entries; also used as heartbeat.
    class AppendEntries
      attr_reader :term, :leader_id, :prev_log_index, :prev_log_term, :entries, :leader_commit_index

      def initialize(term:, leader_id:, prev_log_index:, prev_log_term:, entries:, leader_commit_index:)
        @term = term
        @leader_id = leader_id
        @prev_log_index = prev_log_index
        @prev_log_term = prev_log_term
        @entries = entries
        @leader_commit_index = leader_commit_index
      end
    end

    class AppendEntriesResult
      attr_reader :term, :success

      def initialize(term:, success:)
        @term = term
        @success = success
      end
    end
  end
end
