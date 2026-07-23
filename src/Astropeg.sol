// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "dn404/DN404.sol";
import "./AstropegMirror.sol";
import "./Ownable.sol";

interface IAstropegArt {
    function tokenURI(uint256 id, uint256 seed) external view returns (string memory);
    function placeholderURI(uint256 id) external view returns (string memory);
}

/// @title Astropeg ($ASTROPEG)
/// @notice ERC-20 + NFT hybrid (DN404). 1 whole $ASTROPEG = 1 fully on-chain Astropeg NFT.
///         "The original space dog. 1969. Still out there."
contract Astropeg is DN404, Ownable {
    string private constant _NAME   = "Astropeg";
    string private constant _SYMBOL = "ASTROPEG";
    uint256 private constant _SUPPLY = 20_000 * 1e18;

    IAstropegArt public immutable art;

    uint256 public seedSalt;
    bool public revealed;
    uint256 public revealBlock;

    bool public launched;
    mapping(address => bool) public gateBypass;

    error TradingNotLaunched();
    error AlreadyRevealed();
    error NoCommit();
    error TooEarly();
    error RevealExpired();

    constructor(address initialSupplyOwner, address artAddress) {
        art = IAstropegArt(artAddress);
        address mirrorAddr = address(new AstropegMirror(msg.sender));
        _initializeDN404(_SUPPLY, initialSupplyOwner, mirrorAddr);
        gateBypass[msg.sender] = true;
        gateBypass[initialSupplyOwner] = true;
        gateBypass[address(this)] = true;
    }

    function name() public pure override returns (string memory) { return _NAME; }
    function symbol() public pure override returns (string memory) { return _SYMBOL; }

    function seedOf(uint256 id) public view returns (uint256) {
        return uint256(keccak256(abi.encodePacked(seedSalt, id)));
    }

    function _tokenURI(uint256 id) internal view override returns (string memory) {
        if (!revealed) return art.placeholderURI(id);
        return art.tokenURI(id, seedOf(id));
    }

    function renderToken(uint256 id) external view returns (string memory) {
        if (!revealed) return art.placeholderURI(id);
        return art.tokenURI(id, seedOf(id));
    }

    function commitReveal() external onlyOwner {
        if (revealed) revert AlreadyRevealed();
        revealBlock = block.number + 5;
    }
    function reveal() external {
        if (revealed) revert AlreadyRevealed();
        if (revealBlock == 0) revert NoCommit();
        if (block.number <= revealBlock) revert TooEarly();
        bytes32 bh = blockhash(revealBlock);
        if (bh == bytes32(0)) revert RevealExpired();
        seedSalt = uint256(keccak256(abi.encodePacked(bh, address(this))));
        revealed = true;
    }

    function setGateBypass(address a, bool ok) external onlyOwner { gateBypass[a] = ok; }
    function launch() external onlyOwner { launched = true; }

    function _transfer(address from, address to, uint256 amount) internal override {
        if (!launched && !gateBypass[from] && !gateBypass[to]) revert TradingNotLaunched();
        super._transfer(from, to, amount);
    }

    function mirror() external view returns (address) {
        return _getDN404Storage().mirrorERC721;
    }

    /// @notice Enumerate the NFT ids held by `owner` (for the website collection view).
    function tokensOfOwner(address owner) external view returns (uint256[] memory) {
        return _ownedIds(owner, 0, type(uint256).max);
    }
}
