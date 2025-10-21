Decentralized Treasure Map Smart Contract

Overview

The Decentralized Treasure Map Contract is a gamified Clarity smart contract that allows users to create and participate in treasure hunts on the Stacks blockchain, with clues hidden across Bitcoin block heights.
Participants discover clues and solve puzzles leading to a reward locked within the contract. The first user to provide the correct solution claims the treasure.

⚙️ Core Features
1. Create a Treasure Map

The creator funds a reward in STX and defines:

A target Bitcoin block height

A hashed solution (for verifying the winner)

A series of clues, each linked to specific block heights

The clues are stored on-chain using block-clues, and the map metadata is recorded in treasure-maps.

Function:

(create-treasure-map reward-amount target-block solution-hash clue-blocks clue-texts)


Returns: (ok map-id) — the newly created map ID.

2. Discover a Clue

Participants can uncover clues only when the Bitcoin chain reaches the block height associated with them.

Function:

(discover-clue map-id)


Checks if the treasure map is still active.

Verifies that a clue exists at the current block height.

Records the clue as discovered by the user.

Returns: (ok clue-data) — the discovered clue text.

3. Claim the Treasure

A participant submits the correct solution (as a string). The contract hashes the input and verifies it matches the stored hash.

Function:

(claim-treasure map-id solution)


Ensures the map is active and unclaimed.

Verifies the provided solution’s hash.

Transfers the locked STX reward to the winner.

Marks the map as claimed and inactive.

Returns:

(ok { message: "Treasure claimed!", reward: <amount> })

4. Cancel a Treasure Map

The creator can cancel their map only if no one has claimed it yet. The reward is refunded to the creator.

Function:

(cancel-treasure-map map-id)

📖 Read-Only Functions
Function	Description
(get-treasure-map map-id)	Returns metadata of a treasure map
(get-clue-at-block map-id block-num)	Fetches the clue stored for a given block
(get-discovered-clues map-id user)	Lists the clues a user has found
(get-map-count)	Returns the total number of treasure maps created
🧩 Private Helpers

store-clues: Saves up to 10 clues per treasure map.

store-clue-at-index: Inserts each clue into the block-clues map using its block height.

🛡️ Error Codes
Code	Constant	Meaning
u100	err-owner-only	Action restricted to map creator
u101	err-not-found	Map or clue not found
u102	err-already-claimed	Map already claimed
u103	err-invalid-solution	Solution hash mismatch
u104	err-insufficient-funds	Reward transfer failed
u105	err-map-not-active	Map is inactive or canceled
💎 Data Structures
Treasure Maps

Stores metadata about each treasure hunt:

{
  creator: principal,
  reward-amount: uint,
  target-block-height: uint,
  clue-hash: (buff 32),
  is-active: bool,
  is-claimed: bool,
  winner: (optional principal)
}

Block Clues

Stores text clues associated with Bitcoin block heights:

{ clue-text: (string-ascii 256) }

Discovered Clues

Tracks the list of clue blocks each participant has found:

{ clues-found: (list 10 uint) }

🔒 Security & Design Notes

Rewards are securely held by the contract until a valid claim is made.

Only the map creator can cancel and withdraw unclaimed rewards.

The use of sha256 ensures solution verification integrity.

Maps are automatically deactivated once claimed or canceled.

🧠 Example Use Case

Alice creates a treasure map with 5 hidden clues and a 100 STX reward.

Clues become discoverable as Bitcoin blocks reach the designated heights.

Bob discovers all clues, deciphers the final solution, and submits it.

The contract verifies the hash and transfers 100 STX to Bob.

The map is marked as claimed.

🧾 License

This contract is open-source under the MIT License.