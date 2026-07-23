// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;
import "dn404/DN404Mirror.sol";

/// @title AstropegMirror - the ERC-721 face of $ASTROPEG.
contract AstropegMirror is DN404Mirror {
    constructor(address deployer) DN404Mirror(deployer) {}
}
