# frozen_string_literal: true

module RubyRaft
  class LogEntry
    attr_reader :term, :command

    def initialize(term:, command:)
      @term = term
      @command = command
    end
  end

  class Log
    def initialize
      # The Raft log is traditionally 1-indexed. Index 0 is a dummy or nil slot.
      @entries = [nil]
    end

    def entry_at(index)
      return nil if index < 1 || index >= @entries.length

      @entries[index]
    end

    def term_at(index)
      entry = entry_at(index)
      entry ? entry.term : 0
    end

    def last_index
      @entries.length - 1
    end

    def last_term
      term_at(last_index)
    end

    def append(entry)
      @entries << entry
      last_index
    end

    # If an existing entry conflicts with a new one (same index but different terms),
    # delete the existing entry and all that follow it.
    def truncate_from(index)
      return if index > @entries.length || index < 1

      @entries.slice!(index..-1)
    end

    def entries_from(index)
      return [] if index >= @entries.length || index < 1

      @entries[index..-1]
    end
    
    # Returns an array of LogEntry objects (excluding the dummy index 0)
    def entries
      @entries[1..-1] || []
    end
  end
end
