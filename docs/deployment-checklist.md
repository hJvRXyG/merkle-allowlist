# Deployment checklist

- [ ] Build the off-chain Merkle tree from the final allowlist.
- [ ] Confirm every leaf is `keccak256(abi.encodePacked(account))`.
- [ ] Save the tree, proofs, and root in a versioned location.
- [ ] Run `./scripts/compile.sh` and inspect the ABI.
- [ ] Deploy `MerkleAllowlist` with the committed root.
- [ ] Record the deployment address and block number.
- [ ] Verify the source on the block explorer if supported.
- [ ] Announce the claim window and proof request process.
- [ ] Pause claims if the root or leaf format needs correction.

## Pre-flight checks

- [ ] The root is not `bytes32(0)`.
- [ ] The owner address is the intended admin.
- [ ] At least one test proof resolves with `verify`.
- [ ] A second claim from the same leaf reverts.
- [ ] A proof longer than 32 hashes is rejected.
- [ ] `pause` and `unpause` work from the owner account.
- [ ] Non-owner pause attempts revert with `NotOwner`.

## After deployment

- [ ] Check `totalClaims` after the first claim.
- [ ] Confirm `claimRecord` returns the expected timestamp.
- [ ] Export the ABI for frontend and script use.
- [ ] Keep a copy of the exact source used for deployment.
