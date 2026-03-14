# frozen_string_literal: true

require 'spec_helper'

RSpec.describe RubyRaft::NetworkSimulator do
  let(:network) { described_class.new }
  
  # Stub nodes simply checking that `handle_rpc` actually invokes when called
  let(:node1) { double('Node', id: 1, handle_rpc: 'response1') }
  let(:node2) { double('Node', id: 2, handle_rpc: 'response2') }
  let(:node3) { double('Node', id: 3, handle_rpc: 'response3') }

  before do
    allow(node1).to receive(:network=)
    allow(node2).to receive(:network=)
    allow(node3).to receive(:network=)

    network.register_node(node1)
    network.register_node(node2)
    network.register_node(node3)
  end

  describe '#register_node' do
    it 'assigns the network reference to the node' do
      new_node = double('Node', id: 4)
      expect(new_node).to receive(:network=).with(network)
      
      network.register_node(new_node)
    end
  end

  describe '#send_rpc' do
    it 'calls handle_rpc on the receiving node' do
      expect(node2).to receive(:handle_rpc).with('ping').and_return('pong')
      result = network.send_rpc(1, 2, 'ping')
      expect(result).to eq('pong')
    end
    
    it 'returns nil if communicating to a partition' do
      network.partition(1, 2)
      expect(node2).not_to receive(:handle_rpc)
      
      result = network.send_rpc(1, 2, 'ping')
      expect(result).to be_nil
    end
    
    it 'does not affect inverse communication if explicitly un-partitioned' do
      network.partition(1, 2)
      network.heal_partition(1, 2)
      
      expect(node2).to receive(:handle_rpc).and_return('ok')
      expect(network.send_rpc(1, 2, 'hello')).to eq('ok')
    end
  end

  describe '#broadcast_rpc' do
    it 'dispatches messages to all connected endpoints except the sender' do
      expect(node2).to receive(:handle_rpc).and_return('pong2')
      expect(node3).to receive(:handle_rpc).and_return('pong3')
      expect(node1).not_to receive(:handle_rpc)
      
      results = network.broadcast_rpc(1, 'ping')
      
      expect(results.length).to eq(2)
      expect(results[2]).to eq('pong2')
      expect(results[3]).to eq('pong3')
    end

    it 'ignores partitioned nodes during the broadcast loop' do
      network.partition(1, 3) 
      
      expect(node2).to receive(:handle_rpc).and_return('pong2')
      expect(node3).not_to receive(:handle_rpc)
      
      results = network.broadcast_rpc(1, 'ping')
      
      expect(results.length).to eq(1)
      expect(results[2]).to eq('pong2')
      expect(results[3]).to be_nil
    end
  end
  
  describe 'partition management' do
    it 'can partition nodes safely regardless of order' do
      network.partition(3, 1) # Reverse order!
      expect(network.can_communicate?(1, 3)).to be(false)
      expect(network.can_communicate?(3, 1)).to be(false)
    end
    
    it 'clears all partitions properly' do
      network.partition(1, 2)
      network.partition(1, 3)
      network.heal_all
      
      expect(network.can_communicate?(1, 2)).to be(true)
      expect(network.can_communicate?(1, 3)).to be(true)
    end
  end
end
