# merkle-allowlist

A small Solidity exercise for learning how Merkle allowlists work. The contract stores one root, lets an address claim once, and keeps a timestamp for each claim.

Source: https://github.com/hJvRXyG/merkle-allowlist

## What it does

- Binds each leaf to the caller with `keccak256(abi.encodePacked(account))`.
- Checks a sorted-pair Merkle proof against the immutable root.
- Records `claimed` and `claimedAt` per leaf.
- Keeps a public `totalClaims` counter.
- Lets the owner pause and unpause claims.

## Usage

Deploy with a root built from the addresses you want to allow:

```solidity
bytes32 root = 0x...;
MerkleAllowlist allowlist = new MerkleAllowlist(root);
```

Claim with the sibling hashes for your leaf:

```solidity
allowlist.claim(proof, allowlist.leafFor(msg.sender));
```

## Edge cases

- A proof longer than 32 hashes is rejected.
- A leaf that does not match `msg.sender` is rejected.
- Claiming twice from the same leaf reverts.
- Pausing only blocks new claims; existing records stay readable.
- `claimRecord` and `claimRecords` are view helpers for dashboards.
- Proofs must use the same sorted-pair convention as the contract.

## Tests and checks

This repo has no Foundry or Hardhat setup. Compile the standalone contract with:

```sh
./scripts/compile.sh
```

Then inspect `build/MerkleAllowlist.abi` and `build/MerkleAllowlist.bin`.

## Limitations

- The root is immutable, so a new allowlist needs a new deployment.
- There is no refund or token transfer logic here.
- The contract assumes the caller can obtain a correct proof off-chain.
