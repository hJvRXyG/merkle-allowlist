# Gas and storage notes

## Storage

- `merkleRoot` and `owner` are immutable, so they are baked into bytecode and not read from storage.
- `totalClaims` uses one storage slot and changes once per claim.
- `paused` uses one storage slot and changes only through owner actions.
- `_claims` maps a leaf hash to a packed struct: one bool plus one uint64 fit in a single slot.

## Claim cost

A claim writes the packed claim record and increments `totalClaims`. The proof loop is the main variable cost:

- Each proof level adds one `keccak256` call.
- The depth limit is 32, which keeps worst-case gas bounded.
- Sorted-pair hashing avoids an extra position bit in the proof.

## View helpers

`isClaimed`, `claimRecord`, and `claimRecords` are read-only. `claimRecords` loops over the input array, so callers should batch reasonably sized lists.

## Deployment notes

The root is immutable. Rebuilding the allowlist requires a new deployment and a new root. Keep the off-chain tree and the deployed root in sync before announcing claims.
