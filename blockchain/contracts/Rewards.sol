// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";

interface ITrustToken {
    function mint(address to, uint256 amount) external;
}

/// @title Rewards
/// @notice Mints TRST on verified, proof-gated actions. The backend wallet holds
///         BACKEND_ROLE and is the only caller of `reward()` — it calls this only
///         AFTER a ZK proof has verified, so emissions are proof-gated off-chain.
///         On-chain anti-abuse: per-(user,action) cooldown + monotonic nonce.
contract Rewards is AccessControl {
    bytes32 public constant BACKEND_ROLE = keccak256("BACKEND_ROLE");

    ITrustToken public immutable token;
    uint256 public cooldown = 30; // seconds, per (user, action)

    mapping(string => uint256) public actionReward;   // action => TRST (18 decimals)
    mapping(bytes32 => uint256) public lastActionAt;  // keccak(user,action) => ts
    uint256 public nonce;

    event Rewarded(
        address indexed user,
        string action,
        uint256 amount,
        uint256 nonce
    );
    event ActionConfigured(string action, uint256 amount);

    constructor(address admin, address backend, address token_) {
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(BACKEND_ROLE, backend);
        token = ITrustToken(token_);

        // sensible defaults (1 TRST = 1e18); admin can retune via setActionReward.
        _setAction("verification", 10 ether);
        _setAction("streak", 5 ether);
        _setAction("complete_profile", 20 ether);
        _setAction("referral", 15 ether);
        _setAction("data_minimal_checkin", 8 ether);
        _setAction("vendor_onboard", 50 ether);
        _setAction("vendor_accept_zk", 12 ether);
        _setAction("vendor_volume_milestone", 40 ether);
    }

    function setActionReward(string calldata action, uint256 amount)
        external
        onlyRole(DEFAULT_ADMIN_ROLE)
    {
        _setAction(action, amount);
    }

    function setCooldown(uint256 seconds_) external onlyRole(DEFAULT_ADMIN_ROLE) {
        cooldown = seconds_;
    }

    /// @notice Mint the configured reward for `action` to `user`. Backend-only.
    function reward(address user, string calldata action)
        external
        onlyRole(BACKEND_ROLE)
        returns (uint256 amount)
    {
        amount = actionReward[action];
        require(amount > 0, "unknown action");
        bytes32 key = keccak256(abi.encodePacked(user, action));
        require(
            block.timestamp >= lastActionAt[key] + cooldown,
            "action on cooldown"
        );
        lastActionAt[key] = block.timestamp;
        unchecked {
            nonce++;
        }
        token.mint(user, amount);
        emit Rewarded(user, action, amount, nonce);
    }

    function _setAction(string memory action, uint256 amount) internal {
        actionReward[action] = amount;
        emit ActionConfigured(action, amount);
    }
}
