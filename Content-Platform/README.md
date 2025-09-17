# SocialHub: Decentralized Community Content Platform

A blockchain-powered social media ecosystem built on the Stacks blockchain that enables users to create, share, and monetize content through community voting, reputation-based governance, and STX economic incentives.

## Features

- **Democratic Content Curation**: Community-driven voting system for content quality assessment
- **Transparent Reputation Scoring**: User reputation based on content creation and community engagement
- **Premium Content Promotion**: Feature content through reputation requirements or STX payments
- **Decentralized Governance**: Community-driven platform management with admin controls
- **Economic Incentives**: Monetization through content boosting and fee distribution

## Smart Contract Overview

### Core Components

1. **Content Management**: Create, activate, and deactivate content posts
2. **Voting System**: Upvote and downvote content with anti-spam measures
3. **User Profiles**: Track reputation, content count, and voting activity
4. **Featured Content**: Promote high-quality content through community consensus
5. **Economic Layer**: STX-based content boosting and platform fee system

### Key Constants

- **Default Fee Rate**: 5%
- **Minimum Reputation for Promotion**: 10 points
- **Vote Window Duration**: 10 blocks
- **Maximum Platform Fee**: 20%
- **Minimum Boost Amount**: 100,000 microSTX
- **Maximum Content Category Length**: 20 characters
- **Maximum Description Length**: 50 characters

## Function Reference

### Content Functions

#### `create-content`
```clarity
(create-content (content-category (string-ascii 20)))
```
Creates a new content post with specified category.

**Parameters:**
- `content-category`: Category classification (1-20 characters)

**Returns:** Content ID (uint)

#### `deactivate-content`
```clarity
(deactivate-content (content-id uint))
```
Deactivates content (author or admin only).

#### `reactivate-content`
```clarity
(reactivate-content (content-id uint))
```
Reactivates previously deactivated content (author only).

### Voting Functions

#### `upvote-content`
```clarity
(upvote-content (content-id uint))
```
Submit an upvote for content. Increases author reputation and content visibility.

**Restrictions:**
- Cannot vote on own content
- One vote per user per content
- Content must be active

#### `remove-upvote`
```clarity
(remove-upvote (content-id uint))
```
Remove a previously cast upvote within the vote window (10 blocks).

### Promotion Functions

#### `feature-content`
```clarity
(feature-content (content-id uint) (feature-description (string-ascii 50)))
```
Feature content in the showcase section.

**Requirements:**
- Admin privileges OR minimum reputation (10 points)
- Content must be active
- Description required (1-50 characters)

#### `boost-content`
```clarity
(boost-content (content-id uint) (boost-amount uint))
```
Boost content visibility with STX payment.

**Process:**
1. Platform fee deducted (default 5%)
2. Remaining amount sent to content author
3. Content automatically featured
4. Minimum boost: 100,000 microSTX

### Administration Functions

#### `set-platform-fee-rate`
```clarity
(set-platform-fee-rate (new-fee-rate uint))
```
Update platform fee percentage (admin only, max 20%).

#### `set-promotion-threshold`
```clarity
(set-promotion-threshold (new-threshold uint))
```
Update minimum reputation required for content promotion (admin only).

#### `transfer-admin`
```clarity
(transfer-admin (new-admin principal))
```
Transfer administrative privileges to new address (admin only).

### Read-Only Functions

#### `get-content-details`
Returns complete content information including author, creation time, votes, and status.

#### `get-user-profile`
Returns user statistics including reputation score, content count, and voting activity.

#### `has-user-voted`
Checks if a specific user has voted on specific content.

#### `is-content-featured`
Verifies if content is currently featured in the showcase.

#### `get-platform-fee-rate`
Returns current platform fee percentage.

#### `get-total-content-count`
Returns total number of content posts created on the platform.

## Data Structures

### Content Record
```clarity
{
  author: principal,
  created-at: uint,
  upvotes: uint,
  category: (string-ascii 20),
  is-active: bool
}
```

### User Profile
```clarity
{
  reputation-score: uint,
  content-count: uint,
  votes-cast: uint,
  joined-at: uint
}
```

### Featured Content
```clarity
{
  featured-at: uint,
  description: (string-ascii 50)
}
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 1000 | ERR-UNAUTHORIZED-ACCESS | User lacks required permissions |
| 1001 | ERR-DUPLICATE-VOTE-ATTEMPT | User already voted on this content |
| 1002 | ERR-CONTENT-NOT-FOUND | Content does not exist or is inactive |
| 1003 | ERR-SELF-VOTING-PROHIBITED | Cannot vote on own content |
| 1004 | ERR-VOTE-WINDOW-CLOSED | Vote removal window expired |
| 1005 | ERR-INVALID-INPUT-VALUE | Invalid parameter value |
| 1006 | ERR-TRANSACTION-FAILED | STX transfer failed |
| 1007 | ERR-CONTENT-TOO-LONG | Content exceeds length limit |
| 1008 | ERR-DESCRIPTION-LIMIT-EXCEEDED | Description too long |
| 1009 | ERR-INVALID-CONTENT-ID | Content ID out of range |
| 1010 | ERR-REQUIRED-FIELD-EMPTY | Required field is empty |

## Usage Examples

### Creating Content
```clarity
;; Create a new technology-related post
(contract-call? .socialhub create-content "technology")
```

### Voting on Content
```clarity
;; Upvote content with ID 5
(contract-call? .socialhub upvote-content u5)
```

### Boosting Content
```clarity
;; Boost content with 1 STX payment
(contract-call? .socialhub boost-content u5 u1000000)
```

### Featuring Content
```clarity
;; Feature content with custom description
(contract-call? .socialhub feature-content u5 "Exceptional technical analysis")
```

## Economic Model

### Revenue Distribution
- **Content Boost Payments**: Split between content author (95%) and platform (5% default)
- **Platform Fees**: Configurable by admin (0-20% range)
- **Reputation Rewards**: Authors gain reputation points for each upvote received

### Reputation System
- **Earning Reputation**: Create content (+0 initial), receive upvotes (+1 each)
- **Using Reputation**: Feature content (10+ reputation required)
- **Reputation Benefits**: Higher reputation enables content promotion privileges

## Security Features

- **Anti-Spam Measures**: One vote per user per content, no self-voting
- **Vote Window**: Limited time to remove votes (10 blocks)
- **Authorization Checks**: Role-based access control for admin functions
- **Input Validation**: Comprehensive parameter validation and sanitization
- **Economic Incentives**: Aligned incentives to promote quality content

## Deployment Notes

1. Contract deployer becomes initial platform admin
2. All configuration constants are set to sensible defaults
3. User profiles are automatically initialized on first interaction
4. Content IDs start from 0 and increment sequentially

## Integration Considerations

- **External Indexing**: Content discovery requires off-chain indexing service
- **Frontend Integration**: Read-only functions provide comprehensive data access
- **Wallet Integration**: Supports standard Stacks wallet interactions
- **Event Monitoring**: Track contract events for real-time updates