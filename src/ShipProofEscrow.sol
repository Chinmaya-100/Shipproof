// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "./MockUSDC.sol";

/// One deal = one milestone. No owner and no admin withdraw.
contract ShipProofEscrow {
    enum State { None, Created, Funded, Submitted, Disputed, Closed }
    enum Outcome { Approved, Claimed, Ruled, TimedOut, Refunded }

    struct Deal {
        address client;
        address freelancer;
        address arbiter;
        uint256 amount;
        uint64 deadline;      // submit by this time
        uint64 reviewWindow;  // seconds
        uint64 since;         // time of submission or dispute
        bytes32 fileHash;
        State state;
    }

    uint64 public constant ARBITER_TIMEOUT = 7 days;
    MockUSDC public immutable token;
    uint256 public count;
    mapping(uint256 => Deal) private deals;

    event Created(uint256 indexed id, address indexed client, address indexed freelancer, uint256 amount);
    event Funded(uint256 indexed id);
    event Submitted(uint256 indexed id, bytes32 fileHash);
    event Disputed(uint256 indexed id);
    event Closed(uint256 indexed id, Outcome outcome, uint256 toFreelancer, uint256 toClient);

    constructor(MockUSDC _token) { token = _token; }

    function getDeal(uint256 id) external view returns (Deal memory) { return deals[id]; }

    function create(address freelancer, address arbiter, uint256 amount, uint64 deadline, uint64 reviewWindow)
        external returns (uint256 id)
    {
        require(freelancer != address(0) && freelancer != msg.sender, "bad freelancer");
        require(arbiter != address(0) && arbiter != msg.sender && arbiter != freelancer, "bad arbiter");
        require(amount > 0 && deadline > block.timestamp && reviewWindow > 0, "bad terms");
        id = ++count;
        deals[id] = Deal(msg.sender, freelancer, arbiter, amount, deadline, reviewWindow, 0, 0, State.Created);
        emit Created(id, msg.sender, freelancer, amount);
    }

    function fund(uint256 id) external {
        Deal storage d = deals[id];
        require(d.state == State.Created && msg.sender == d.client, "not allowed");
        require(block.timestamp <= d.deadline, "expired");
        d.state = State.Funded;
        require(token.transferFrom(msg.sender, address(this), d.amount), "transfer failed");
        emit Funded(id);
    }

    function submit(uint256 id, bytes32 fileHash) external {
        Deal storage d = deals[id];
        require(d.state == State.Funded && msg.sender == d.freelancer, "not allowed");
        require(block.timestamp <= d.deadline, "deadline passed");
        d.state = State.Submitted;
        d.fileHash = fileHash;
        d.since = uint64(block.timestamp);
        emit Submitted(id, fileHash);
    }

    function approve(uint256 id) external {
        Deal storage d = deals[id];
        require(d.state == State.Submitted && msg.sender == d.client, "not allowed");
        _close(id, d.amount, Outcome.Approved);
    }

    /// Client stayed silent: the freelancer claims after the window.
    function claim(uint256 id) external {
        Deal storage d = deals[id];
        require(d.state == State.Submitted && msg.sender == d.freelancer, "not allowed");
        require(block.timestamp > uint256(d.since) + d.reviewWindow, "window open");
        _close(id, d.amount, Outcome.Claimed);
    }

    function dispute(uint256 id) external {
        Deal storage d = deals[id];
        require(d.state == State.Submitted && msg.sender == d.client, "not allowed");
        require(block.timestamp <= uint256(d.since) + d.reviewWindow, "window closed");
        d.state = State.Disputed;
        d.since = uint64(block.timestamp);
        emit Disputed(id);
    }

    /// freelancerBps: 10000 = everything to the freelancer.
    function resolve(uint256 id, uint256 freelancerBps) external {
        Deal storage d = deals[id];
        require(d.state == State.Disputed && msg.sender == d.arbiter, "not allowed");
        require(freelancerBps <= 10000, "bad split");
        _close(id, d.amount * freelancerBps / 10000, Outcome.Ruled);
    }

    /// Arbiter silent for 7 days: either side can trigger a 50/50 split.
    function timeoutSplit(uint256 id) external {
        Deal storage d = deals[id];
        require(d.state == State.Disputed && (msg.sender == d.client || msg.sender == d.freelancer), "not allowed");
        require(block.timestamp > uint256(d.since) + ARBITER_TIMEOUT, "too early");
        _close(id, d.amount / 2, Outcome.TimedOut);
    }

    function refund(uint256 id) external {
        Deal storage d = deals[id];
        require(d.state == State.Funded && msg.sender == d.client, "not allowed");
        require(block.timestamp > d.deadline, "deadline not passed");
        _close(id, 0, Outcome.Refunded);
    }

    // State changes before transfers, so a deal can never pay twice.
    function _close(uint256 id, uint256 toFreelancer, Outcome o) private {
        Deal storage d = deals[id];
        uint256 toClient = d.amount - toFreelancer;
        d.state = State.Closed;
        if (toFreelancer > 0) require(token.transfer(d.freelancer, toFreelancer), "transfer failed");
        if (toClient > 0) require(token.transfer(d.client, toClient), "transfer failed");
        emit Closed(id, o, toFreelancer, toClient);
    }
}
