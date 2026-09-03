// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Merkle proof allowlist with single-claim records
/// @notice Stores an immutable Merkle root and lets each account claim once.
/// @dev Leaves are bound to the caller as keccak256(abi.encodePacked(account)).
library MerkleProof {
    /// @notice Maximum accepted proof depth.
    uint256 internal constant MAX_DEPTH = 32;

    /// @notice Verifies a sorted-pair Merkle proof.
    /// @param proof Sibling hashes from the leaf to the root.
    /// @param root Expected Merkle root.
    /// @param leaf Leaf hash to verify.
    /// @return True when the proof resolves to the root.
    function verify(bytes32[] calldata proof, bytes32 root, bytes32 leaf) internal pure returns (bool) {
        if (proof.length > MAX_DEPTH) {
            return false;
        }

        bytes32 computed = leaf;
        for (uint256 i = 0; i < proof.length; i++) {
            bytes32 sibling = proof[i];
            if (computed <= sibling) {
                computed = keccak256(abi.encodePacked(computed, sibling));
            } else {
                computed = keccak256(abi.encodePacked(sibling, computed));
            }
        }
        return computed == root;
    }
}

/// @title MerkleAllowlist
/// @notice Records one claim per allowlisted account using a Merkle proof.
/// @dev The contract is intentionally self-contained and uses no external imports.
contract MerkleAllowlist {
    /// @notice Claim state for one leaf.
    /// @param claimed Whether the leaf has been consumed.
    /// @param claimedAt Block timestamp when the claim was recorded.
    struct ClaimRecord {
        bool claimed;
        uint64 claimedAt;
    }

    /// @notice Immutable root committed at deployment.
    bytes32 public immutable merkleRoot;

    /// @notice Account allowed to pause and unpause claims.
    address public immutable owner;

    /// @notice Maximum proof length accepted by claim and verify helpers.
    uint256 public constant MAX_PROOF_LENGTH = 32;

    /// @notice Total number of successful claims.
    uint256 public totalClaims;

    /// @notice When true, claim calls revert.
    bool public paused;

    mapping(bytes32 => ClaimRecord) private _claims;

    /// @notice Emitted when an account consumes its leaf.
    event Claimed(address indexed account, bytes32 indexed leaf, uint64 claimedAt, uint256 totalClaims);

    /// @notice Emitted when the owner pauses claims.
    event ClaimsPaused(address indexed by);

    /// @notice Emitted when the owner unpauses claims.
    event ClaimsUnpaused(address indexed by);

    /// @notice Emitted at deployment to make the committed root easy to index.
    event RootCommitted(bytes32 indexed root, address indexed owner);

    error ZeroRoot();
    error ZeroAddress();
    error ProofTooLong(uint256 length);
    error AccountLeafMismatch(address account, bytes32 supplied, bytes32 expected);
    error AlreadyClaimed(address account, bytes32 leaf);
    error InvalidMerkleProof(bytes32 leaf);
    error ClaimsArePaused();
    error NotOwner(address caller);
    error AlreadyPaused();
    error NotPaused();

    modifier onlyOwner() {
        if (msg.sender != owner) {
            revert NotOwner(msg.sender);
        }
        _;
    }

    /// @notice Deploys the allowlist with a fixed Merkle root.
    /// @param root_ Merkle root over account leaves.
    constructor(bytes32 root_) {
        if (root_ == bytes32(0)) {
            revert ZeroRoot();
        }
        merkleRoot = root_;
        owner = msg.sender;
        emit RootCommitted(root_, msg.sender);
    }

    /// @notice Returns the canonical leaf for an account.
    /// @param account Address to hash into a leaf.
    /// @return keccak256(abi.encodePacked(account)).
    function leafFor(address account) public pure returns (bytes32) {
        if (account == address(0)) {
            revert ZeroAddress();
        }
        return keccak256(abi.encodePacked(account));
    }

    /// @notice Claims the caller's allowlist entry.
    /// @param proof Sibling hashes from the caller leaf to the committed root.
    /// @param leaf Must equal leafFor(msg.sender).
    /// @return True when the claim is recorded.
    function claim(bytes32[] calldata proof, bytes32 leaf) external returns (bool) {
        if (paused) {
            revert ClaimsArePaused();
        }

        bytes32 expected = leafFor(msg.sender);
        if (leaf != expected) {
            revert AccountLeafMismatch(msg.sender, leaf, expected);
        }
        if (_claims[leaf].claimed) {
            revert AlreadyClaimed(msg.sender, leaf);
        }
        if (proof.length > MAX_PROOF_LENGTH) {
            revert ProofTooLong(proof.length);
        }
        if (!MerkleProof.verify(proof, merkleRoot, leaf)) {
            revert InvalidMerkleProof(leaf);
        }

        uint64 claimedAt = uint64(block.timestamp);
        _claims[leaf] = ClaimRecord({claimed: true, claimedAt: claimedAt});
        totalClaims += 1;
        emit Claimed(msg.sender, leaf, claimedAt, totalClaims);
        return true;
    }

    /// @notice Checks whether a leaf has been claimed.
    /// @param leaf Leaf hash to inspect.
    /// @return True when the leaf has a claim record.
    function isClaimed(bytes32 leaf) external view returns (bool) {
        return _claims[leaf].claimed;
    }

    /// @notice Returns the claim record for an account.
    /// @param account Address to look up.
    /// @return claimed Whether the account has claimed.
    /// @return claimedAt Timestamp of the claim, or zero.
    function claimRecord(address account) external view returns (bool claimed, uint64 claimedAt) {
        ClaimRecord storage record = _claims[leafFor(account)];
        return (record.claimed, record.claimedAt);
    }

    /// @notice Batch view for dashboards and scripts.
    /// @param accounts Addresses to inspect.
    /// @return claimedFlags Claimed state per account.
    /// @return timestamps Claim timestamps per account.
    function claimRecords(address[] calldata accounts)
        external
        view
        returns (bool[] memory claimedFlags, uint64[] memory timestamps)
    {
        uint256 length = accounts.length;
        claimedFlags = new bool[](length);
        timestamps = new uint64[](length);
        for (uint256 i = 0; i < length; i++) {
            ClaimRecord storage record = _claims[leafFor(accounts[i])];
            claimedFlags[i] = record.claimed;
            timestamps[i] = record.claimedAt;
        }
    }

    /// @notice Verifies a proof without changing state.
    /// @param leaf Leaf hash to verify.
    /// @param proof Sibling hashes from the leaf to the root.
    /// @return True when the proof is valid and within the depth limit.
    function verify(bytes32 leaf, bytes32[] calldata proof) external view returns (bool) {
        if (proof.length > MAX_PROOF_LENGTH) {
            return false;
        }
        return MerkleProof.verify(proof, merkleRoot, leaf);
    }

    /// @notice Pauses new claims.
    function pause() external onlyOwner {
        if (paused) {
            revert AlreadyPaused();
        }
        paused = true;
        emit ClaimsPaused(msg.sender);
    }

    /// @notice Resumes new claims.
    function unpause() external onlyOwner {
        if (!paused) {
            revert NotPaused();
        }
        paused = false;
        emit ClaimsUnpaused(msg.sender);
    }
}
