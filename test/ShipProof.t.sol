// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "../src/ShipProofEscrow.sol";

interface Vm {
    function prank(address) external;
    function warp(uint256) external;
    function expectRevert(bytes calldata) external;
}

contract ShipProofTest {
    Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    MockUSDC usdc;
    ShipProofEscrow esc;
    address client = address(0xC1);
    address worker = address(0xF1);
    address arbiter = address(0xA1);
    uint256 constant AMT = 100e6;
    uint64 deadline;
    uint256 id;

    function setUp() public {
        usdc = new MockUSDC();
        esc = new ShipProofEscrow(usdc);
        usdc.mint(client, AMT);
        deadline = uint64(block.timestamp + 1 days);
        vm.prank(client);
        id = esc.create(worker, arbiter, AMT, deadline, 120);
    }

    function _fund() internal {
        vm.prank(client); usdc.approve(address(esc), AMT);
        vm.prank(client); esc.fund(id);
    }
    function _submit() internal {
        _fund();
        vm.prank(worker); esc.submit(id, keccak256("file"));
    }
    function _paid(uint256 toWorker, uint256 toClient) internal view {
        require(usdc.balanceOf(worker) == toWorker, "worker balance");
        require(usdc.balanceOf(client) == toClient, "client balance");
        require(usdc.balanceOf(address(esc)) == 0, "stuck funds");
    }
    function _fail(address who, string memory why) internal {
        vm.prank(who);
        vm.expectRevert(bytes(why));
    }

    function test_approvePays() public {
        _submit();
        vm.prank(client); esc.approve(id);
        _paid(AMT, 0);
    }
    function test_claimOnlyAfterWindow() public {
        _submit();
        uint256 end = block.timestamp + 120;
        vm.warp(end);
        _fail(worker, "window open"); esc.claim(id);
        vm.warp(end + 1);
        vm.prank(worker); esc.claim(id);
        _paid(AMT, 0);
    }
    function test_noDoublePay() public {
        _submit();
        vm.prank(client); esc.approve(id);
        _fail(client, "not allowed"); esc.approve(id);
    }
    function test_strangerBlocked() public {
        _submit();
        _fail(address(0xBAD), "not allowed"); esc.approve(id);
        _fail(address(0xBAD), "not allowed"); esc.claim(id);
        _fail(worker, "not allowed"); esc.approve(id);
    }
    function test_refundAfterMissedDeadline() public {
        _fund();
        _fail(client, "deadline not passed"); esc.refund(id);
        vm.warp(deadline + 1);
        _fail(worker, "deadline passed"); esc.submit(id, keccak256("late"));
        vm.prank(client); esc.refund(id);
        _paid(0, AMT);
    }
    function test_disputeSplit() public {
        _submit();
        vm.prank(client); esc.dispute(id);
        _fail(client, "not allowed"); esc.resolve(id, 0);
        _fail(arbiter, "bad split"); esc.resolve(id, 10001);
        vm.prank(arbiter); esc.resolve(id, 7000);
        _paid(70e6, 30e6);
    }
    function test_lateDisputeBlocked() public {
        _submit();
        vm.warp(block.timestamp + 121);
        _fail(client, "window closed"); esc.dispute(id);
    }
    function test_silentArbiter() public {
        _submit();
        vm.prank(client); esc.dispute(id);
        _fail(worker, "too early"); esc.timeoutSplit(id);
        vm.warp(block.timestamp + 7 days + 1);
        vm.prank(worker); esc.timeoutSplit(id);
        _paid(50e6, 50e6);
    }
    function testFuzz_splitConservesFunds(uint16 bps) public {
        bps = bps % 10001;
        _submit();
        vm.prank(client); esc.dispute(id);
        vm.prank(arbiter); esc.resolve(id, bps);
        require(usdc.balanceOf(worker) + usdc.balanceOf(client) == AMT, "lost funds");
        require(usdc.balanceOf(address(esc)) == 0, "stuck funds");
    }
}
