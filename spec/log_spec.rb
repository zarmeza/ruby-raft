require 'spec_helper'

RSpec.describe RubyRaft::Log do
  let(:log) { described_class.new }

  it 'initializes with dummy entry at index 0' do
    expect(log.last_index).to eq(0)
    expect(log.last_term).to eq(0)
    expect(log.entries).to be_empty
    expect(log.entry_at(1)).to be_nil
  end

  it 'handles appending entries linearly and tracks the terms and indexes' do
    entry1 = RubyRaft::LogEntry.new(term: 1, command: 'set user 1')
    log.append(entry1)

    expect(log.last_index).to eq(1)
    expect(log.last_term).to eq(1)
    expect(log.entry_at(1)).to eq(entry1)
    expect(log.entries).to eq([entry1])

    entry2 = RubyRaft::LogEntry.new(term: 2, command: 'set user 2')
    log.append(entry2)

    expect(log.last_index).to eq(2)
    expect(log.last_term).to eq(2)
  end

  it 'can safely fetch entries from a specific point' do
    log.append(RubyRaft::LogEntry.new(term: 1, command: 'cmd1'))
    log.append(RubyRaft::LogEntry.new(term: 1, command: 'cmd2'))
    
    expect(log.entries_from(2).length).to eq(1)
    expect(log.entries_from(1).length).to eq(2)
    expect(log.entries_from(3)).to be_empty
  end

  it 'can selectively truncate conflicting entries from a single index' do
    log.append(RubyRaft::LogEntry.new(term: 1, command: 'cmd1')) # index 1
    log.append(RubyRaft::LogEntry.new(term: 1, command: 'cmd2')) # index 2
    log.append(RubyRaft::LogEntry.new(term: 2, command: 'cmd3')) # index 3
    
    expect(log.last_index).to eq(3)
    
    log.truncate_from(2)
    
    expect(log.last_index).to eq(1)
    expect(log.last_term).to eq(1)
    expect(log.entries.length).to eq(1)
  end
end
