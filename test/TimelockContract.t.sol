// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import "forge-std/Test.sol";
import "../src/TimelockContract.sol";

contract TimelockTest is Test {
    TimelockContract public timelock;
    address public user = address(0x123);
    uint256 public constant LOCK_AMOUNT = 1 ether;
    uint256 public constant LOCK_DURATION = 1 days;

    // Set up the contract before each test
    function setUp() public {
        timelock = new TimelockContract();
        vm.deal(user, 10 ether); // Fund user with 10 ETH
    }

    // Test locking ETH
    function testLock() public {
        vm.prank(user);
        timelock.lock{value: LOCK_AMOUNT}(LOCK_DURATION);

        TimelockContract.Lock[] memory userLocks = timelock.getLocks(user);
        assertEq(userLocks.length, 1);
        assertEq(userLocks[0].amount, LOCK_AMOUNT);
        assertEq(userLocks[0].unlockTime, block.timestamp + LOCK_DURATION);
        assertEq(userLocks[0].withdrawn, false);
    }

    // Test withdrawing after lock period
    function testWithdraw() public {
        vm.startPrank(user);
        timelock.lock{value: LOCK_AMOUNT}(LOCK_DURATION);

        // Fast forward time
        vm.warp(block.timestamp + LOCK_DURATION + 1);

        uint256 initialBalance = user.balance;
        timelock.withdraw(0);
        assertEq(user.balance, initialBalance + LOCK_AMOUNT);

        TimelockContract.Lock[] memory userLocks = timelock.getLocks(user);
        assertEq(userLocks[0].withdrawn, true);
        vm.stopPrank();
    }

    // Test withdrawing before lock period
    function test_RevertIf_WithdrawEarly() public {
        vm.startPrank(user);
        timelock.lock{value: LOCK_AMOUNT}(LOCK_DURATION);
        vm.expectRevert(TimelockContract.LockNotExpired.selector);
        timelock.withdraw(0); // Should revert
        vm.stopPrank();
    }

    // Test withdrawing already withdrawn funds
    function test_RevertIf_WithdrawAlreadyWithdrawn() public {
        vm.startPrank(user);
        timelock.lock{value: LOCK_AMOUNT}(LOCK_DURATION);
        vm.warp(block.timestamp + LOCK_DURATION + 1);
        timelock.withdraw(0);
        vm.expectRevert(TimelockContract.AlreadyWithdrawn.selector);
        timelock.withdraw(0); // Should revert
        vm.stopPrank();
    }

    // Test locking with zero amount
    function test_RevertIf_LockZeroAmount() public {
        vm.prank(user);
        vm.expectRevert(TimelockContract.ZeroAmount.selector);
        timelock.lock{value: 0}(LOCK_DURATION); // Should revert
    }

    // Test locking with zero duration
    function test_RevertIf_LockZeroDuration() public {
        vm.prank(user);
        vm.expectRevert(TimelockContract.InvalidLockDuration.selector);
        timelock.lock{value: LOCK_AMOUNT}(0); // Should revert
    }

    // Test withdrawing non-existent lock
    function test_RevertIf_WithdrawNonExistent() public {
        vm.prank(user);
        vm.expectRevert(TimelockContract.NoFundsLocked.selector);
        timelock.withdraw(0); // Should revert
    }

    // Test multiple locks
    function testMultipleLocks() public {
        vm.startPrank(user);
        timelock.lock{value: LOCK_AMOUNT}(LOCK_DURATION);
        timelock.lock{value: LOCK_AMOUNT * 2}(LOCK_DURATION * 2);

        TimelockContract.Lock[] memory userLocks = timelock.getLocks(user);
        assertEq(userLocks.length, 2);
        assertEq(userLocks[0].amount, LOCK_AMOUNT);
        assertEq(userLocks[1].amount, LOCK_AMOUNT * 2);
        vm.stopPrank();
    }

    // Test event emission
    function testLockEvent() public {
        vm.prank(user);
        vm.expectEmit(true, true, true, true);
        emit TimelockContract.Locked(user, LOCK_AMOUNT, block.timestamp + LOCK_DURATION);
        timelock.lock{value: LOCK_AMOUNT}(LOCK_DURATION);
    }
}