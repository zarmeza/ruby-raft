# Ruby Raft

A simple implementation of the [Raft Consensus Algorithm](https://raft.github.io/) written in Ruby. 

This project avoids external network dependencies (like TCP/IP sockets or HTTP servers) by including an in-memory `NetworkSimulator`. This allows you to easily simulate, observe, and test complex distributed systems failures—like split-brain network partitions—instantly on a single machine.

## Features Currently Implemented

*   **Leader Election:** Randomized timeouts, Candidate state transitions, and `RequestVote` RPCs.
*   **Heartbeats:** Leaders broadcast empty `AppendEntries` RPCs to maintain authority and prevent unnecessary elections.
*   **In-Memory Logging:** A 1-indexed append-only log tailored to Raft's specific truncation and term tracking rules.
*   **Network Simulation:** The `NetworkSimulator` can explicitly sever (`partition`) and heal connections between specific nodes to test fault tolerance.

## Setup and Installation

1. Clone the repository.
2. Ensure you have Ruby installed (>= 2.6.0).
3. Install the required development dependencies via Bundler:

```bash
bundle install
```

## Running the Tests

The behavior of the Raft nodes and the network simulator is extensively covered by RSpec. Because the network is simulated in-memory, the entire test suite runs in under a second.

To execute the tests:

```bash
bundle exec rspec
```

## Basic Usage Example

You can boot up a simulated cluster right in a Ruby script or an interactive IRB session. Since the gem is not installed globally yet, you need to tell ruby to include the local `lib` folder in its load path.

If running from an `irb` session in the project root:

```bash
irb -Ilib
```

```ruby
require 'ruby_raft'

# 1. Create a simulated network
network = RubyRaft::NetworkSimulator.new

# 2. Boot up 3 nodes and attach them to the network
node1 = RubyRaft::Node.new(1)
node2 = RubyRaft::Node.new(2)
node3 = RubyRaft::Node.new(3)

network.register_node(node1)
network.register_node(node2)
network.register_node(node3)

# 3. Simulate time passing to trigger an election
node1.force_timeout!
node1.tick

puts node1.state # => :leader
puts node2.state # => :follower
```

## Simulating a Network Partition

You can test how Raft handles split-brain scenarios by explicitly dropping packets between servers:

```ruby
# Sever communication between Node 1 and Node 2
network.partition(1, 2)

# Sever communication between Node 1 and Node 3
network.partition(1, 3)

# Node 1 is now completely isolated. 
# It cannot win an election because it cannot reach a quorum!
node1.force_timeout!
node1.tick

puts node1.state # => :candidate (It voted for itself, but got no other votes)
```
