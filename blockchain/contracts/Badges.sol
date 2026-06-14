// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";

/// @title Badges
/// @notice Soulbound (non-transferable) ERC-721 achievement badges
///         ("Privacy Pioneer", "100 Verifications", "Data-Minimal Certified").
///         Mintable only by the backend (BACKEND_ROLE); transfers are blocked.
contract Badges is ERC721, AccessControl {
    bytes32 public constant BACKEND_ROLE = keccak256("BACKEND_ROLE");

    uint256 public nextTokenId = 1;
    mapping(uint256 => string) public badgeType;

    event BadgeMinted(address indexed to, string badgeType, uint256 tokenId);

    constructor(address admin, address backend) ERC721("ForeignAgent Badge", "FAB") {
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(BACKEND_ROLE, backend);
    }

    function mint(address to, string calldata type_)
        external
        onlyRole(BACKEND_ROLE)
        returns (uint256 tokenId)
    {
        tokenId = nextTokenId++;
        _safeMint(to, tokenId);
        badgeType[tokenId] = type_;
        emit BadgeMinted(to, type_, tokenId);
    }

    /// @dev Soulbound: allow mint (from == 0) and burn (to == 0), block transfers.
    function _update(address to, uint256 tokenId, address auth)
        internal
        override
        returns (address)
    {
        address from = _ownerOf(tokenId);
        require(from == address(0) || to == address(0), "soulbound: non-transferable");
        return super._update(to, tokenId, auth);
    }

    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(ERC721, AccessControl)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }
}
