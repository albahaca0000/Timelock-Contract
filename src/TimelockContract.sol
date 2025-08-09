// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

contract TimelockContract {
    // Struct to store lock details
    struct Lock {
        uint256 amount;
        uint256 unlockTime;
        bool withdrawn;
    }

    // Mapping of user address to their locks
    mapping(address => Lock[]) public locks;

    // Events
    event Locked(address indexed user, uint256 amount, uint256 unlockTime);
    event Withdrawn(address indexed user, uint256 amount, uint256 index);

    // Errors
    error NoFundsLocked();
    error LockNotExpired();
    error AlreadyWithdrawn();
    error InvalidLockDuration();
    error ZeroAmount();
    error WithdrawalFailed();

    // Lock ETH for a specified duration (in seconds)
    function lock(uint256 duration) external payable {
        if (msg.value == 0) revert ZeroAmount();
        if (duration == 0) revert InvalidLockDuration();

        uint256 unlockTime = block.timestamp + duration;
        locks[msg.sender].push(Lock({
            amount: msg.value,
            unlockTime: unlockTime,
            withdrawn: false
        }));

        emit Locked(msg.sender, msg.value, unlockTime);
    }

    // Withdraw ETH from a specific lock
    function withdraw(uint256 index) external {
        if (index >= locks[msg.sender].length) revert NoFundsLocked();
        
        Lock storage userLock = locks[msg.sender][index];
        if (userLock.withdrawn) revert AlreadyWithdrawn();
        if (block.timestamp < userLock.unlockTime) revert LockNotExpired();

        userLock.withdrawn = true;
        uint256 amount = userLock.amount;

        (bool success, ) = msg.sender.call{value: amount}("");
        if (!success) revert WithdrawalFailed();

        emit Withdrawn(msg.sender, amount, index);
    }

    // Get all locks for a user
    function getLocks(address user) external view returns (Lock[] memory) {
        return locks[user];
    }
}