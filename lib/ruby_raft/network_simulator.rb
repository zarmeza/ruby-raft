# frozen_string_literal: true

module RubyRaft
  # An in-memory local network emulator connecting Node objects.
  # Supports explicitly severing and healing connections between specific nodes
  # to test split-brain and network partition scenarios.
  class NetworkSimulator
    attr_reader :nodes
    
    def initialize
      @nodes = {}
      @partitions = [] # Array of sorted node ID pairs: [[1, 2], [3, 4]]
    end

    def register_node(node)
      @nodes[node.id] = node
      node.network = self
    end

    # Explicitly breaks communication between two node IDs
    def partition(id1, id2)
      @partitions << [id1, id2].sort
      @partitions.uniq!
    end

    # Restores communication between two node IDs
    def heal_partition(id1, id2)
      @partitions.delete([id1, id2].sort)
    end

    # Clears all network partitions, restoring the full mesh network
    def heal_all
      @partitions.clear
    end

    # Returns true if a path exists between id1 and id2
    def can_communicate?(id1, id2)
      !@partitions.include?([id1, id2].sort)
    end

    # Emulates a single direct point-to-point RPC dispatch
    def send_rpc(sender_id, receiver_id, rpc_message)
      return nil unless can_communicate?(sender_id, receiver_id)

      receiver = @nodes[receiver_id]
      return nil unless receiver

      receiver.handle_rpc(rpc_message)
    end

    # Broadcasts a message from one node to all others currently physically reachable
    def broadcast_rpc(sender_id, rpc_message)
      results = {}
      
      @nodes.keys.each do |receiver_id|
        next if receiver_id == sender_id
        
        reply = send_rpc(sender_id, receiver_id, rpc_message)
        results[receiver_id] = reply if reply
      end
      
      results
    end
  end
end
