# Wanterra Smart Contract 🤠

A Wild West-themed bounty hunting smart contract built on the Stacks blockchain. This contract allows users to post bounties, manage wanted posters, and claim rewards when deadlines are met.

## 🏛️ Contract Overview

The Wanterra contract operates like a digital saloon where bounty hunters can post and claim bounties. It features a sheriff (contract owner) who can manage the overall operation, including closing/reopening the saloon when needed.

### Key Features

- **Post Bounties**: Create wanted posters with target details, crime descriptions, and reward amounts
- **Claim Bounties**: Collect rewards when bounty deadlines are reached
- **Modify Bounties**: Update bounty details before they're claimed
- **Sheriff Controls**: Administrative functions for contract management
- **Activity Tracking**: Records sheriff (user) activity and bounty statistics

## 🏗️ Contract Structure

### Constants

```clarity
(define-constant sheriff tx-sender)                 ; Contract deployer becomes the sheriff
(define-constant err-sheriff-only (err u200))       ; Sheriff-only function error
(define-constant err-bounty-missing (err u201))     ; Bounty doesn't exist
(define-constant err-access-denied (err u202))      ; Insufficient permissions
(define-constant err-bounty-exists (err u203))      ; Bounty already exists
(define-constant err-bounty-claimed (err u204))     ; Bounty already claimed
(define-constant err-invalid-deadline (err u205))   ; Invalid deadline block
(define-constant err-bounty-locked (err u206))      ; Bounty not yet claimable
```

### Data Storage

**Variables:**
- `bounty-ledger`: Tracks the next bounty ID
- `saloon-closed`: Controls if the contract is operational

**Maps:**
- `wanted-posters`: Stores all bounty information
- `sheriff-records`: Tracks user activity

## 📋 Bounty Structure

Each bounty contains:
- `poster`: Principal who posted the bounty
- `target-name`: Name of the bounty target (100 chars max)
- `crime-details`: Description of the crime (500 chars max)
- `deadline-block`: Block height when bounty becomes claimable
- `bounty-amount`: Reward amount in microSTX
- `claimed`: Whether the bounty has been claimed
- `hunter`: Principal who claimed the bounty (if any)
- `posted-at`: Block height when bounty was posted

## 🚀 Public Functions

### Posting Bounties

#### `post-bounty`
```clarity
(post-bounty (target-name (string-ascii 100)) 
             (crime-details (string-ascii 500)) 
             (deadline-block uint) 
             (bounty-amount uint))
```

**Parameters:**
- `target-name`: Name of the wanted individual
- `crime-details`: Description of the crime committed
- `deadline-block`: Future block when bounty becomes claimable
- `bounty-amount`: Reward amount in microSTX

**Requirements:**
- Saloon must be open
- Deadline must be in the future
- Bounty amount must be greater than 0

**Returns:** `(ok bounty-id)` on success

### Claiming Bounties

#### `claim-bounty`
```clarity
(claim-bounty (bounty-id uint))
```

**Parameters:**
- `bounty-id`: ID of the bounty to claim

**Requirements:**
- Saloon must be open
- Bounty must exist and not be claimed
- Current block height must be >= deadline block

**Effects:**
- Marks bounty as claimed
- Records hunter's principal
- Transfers bounty amount from poster to hunter

**Returns:** `(ok true)` on success

### Managing Bounties

#### `modify-bounty`
```clarity
(modify-bounty (bounty-id uint) 
               (new-target (string-ascii 100)) 
               (new-details (string-ascii 500)))
```

**Parameters:**
- `bounty-id`: ID of the bounty to modify
- `new-target`: Updated target name
- `new-details`: Updated crime details

**Requirements:**
- Must be called by the bounty poster
- Bounty must not be claimed
- Saloon must be open

#### `remove-bounty`
```clarity
(remove-bounty (bounty-id uint))
```

**Parameters:**
- `bounty-id`: ID of the bounty to remove

**Requirements:**
- Must be called by the bounty poster
- Bounty must not be claimed
- Saloon must be open

### Sheriff Functions

#### `close-saloon` / `reopen-saloon`
```clarity
(close-saloon)
(reopen-saloon)
```

**Requirements:**
- Must be called by the sheriff (contract deployer)

**Effects:**
- Prevents/allows new bounties and claims

## 🔍 Read-Only Functions

### Information Retrieval

#### `get-bounty-info`
```clarity
(get-bounty-info (bounty-id uint))
```
Returns complete bounty information or `none` if not found.

#### `get-bounty-ledger`
```clarity
(get-bounty-ledger)
```
Returns the current bounty counter (next ID to be assigned).

#### `get-sheriff-record`
```clarity
(get-sheriff-record (lawman principal))
```
Returns the number of bounties posted by a user.

#### `is-saloon-closed`
```clarity
(is-saloon-closed)
```
Returns `true` if the saloon is closed, `false` otherwise.

#### `can-claim-bounty`
```clarity
(can-claim-bounty (bounty-id uint))
```
Returns `true` if the bounty exists, hasn't been claimed, and the deadline has passed.

#### `get-sheriff`
```clarity
(get-sheriff)
```
Returns the sheriff's (contract deployer's) principal.

#### `did-user-post-bounty`
```clarity
(did-user-post-bounty (bounty-id uint) (lawman principal))
```
Returns `true` if the specified user posted the bounty.

## 💰 Economic Model

- **Bounty Posting**: Free (except transaction fees)
- **Bounty Claims**: Hunters receive the full bounty amount
- **STX Transfer**: Automatic transfer from poster to hunter upon successful claim

## 🛠️ Deployment Instructions

1. **Prerequisites:**
   - Stacks wallet with STX for deployment
   - Clarinet for local testing (recommended)

2. **Deploy Contract:**
   ```bash
   # Using Clarinet
   clarinet deploy

   # Or deploy directly to testnet/mainnet via Stacks CLI
   ```

3. **Verify Deployment:**
   - Check that `get-sheriff` returns your principal
   - Verify `is-saloon-closed` returns `false`

## 📝 Usage Examples

### Posting a Bounty
```clarity
;; Post a bounty for "Bad Pete" with 1000 microSTX reward
(contract-call? .bountyhunter post-bounty 
  "Bad Pete" 
  "Stole horses and terrorized the town" 
  u1000 
  u1000000)
```

### Claiming a Bounty
```clarity
;; Claim bounty #1 after deadline
(contract-call? .bountyhunter claim-bounty u1)
```

### Checking if Bounty is Claimable
```clarity
;; Check if bounty #1 can be claimed
(contract-call? .bountyhunter can-claim-bounty u1)
```

## ⚠️ Security Considerations

1. **Deadline Validation**: Always set realistic deadlines - bounties become immediately claimable once the deadline block is reached
2. **STX Balance**: Ensure bounty posters have sufficient STX balance before claiming attempts
3. **Sheriff Powers**: The sheriff can close the saloon, preventing all operations
4. **Immutable Claims**: Once claimed, bounties cannot be reversed

## 🧪 Testing

### Test Scenarios
1. Post bounties with various parameters
2. Attempt to claim before/after deadline
3. Test modification and removal permissions
4. Verify sheriff-only functions
5. Test saloon closure effects

### Common Test Cases
```clarity
;; Test posting bounty
(post-bounty "Test Target" "Test Crime" (+ stacks-block-height u10) u1000)

;; Test early claim (should fail)
(claim-bounty u1)

;; Test modification by non-poster (should fail)
;; ... (switch to different principal)
(modify-bounty u1 "New Target" "New Crime")
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Test thoroughly with Clarinet
4. Submit a pull request