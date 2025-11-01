## Description

This PR implements the Ballot Manager smart contract for a decentralized voting platform. The contract provides complete election infrastructure from ballot creation through vote casting to result finalization on the Stacks blockchain.

## Features Implemented

### Core Functionality
- **Ballot Creation**: Create customizable voting ballots with multiple options and time constraints
- **Option Management**: Add and configure voting options for each ballot
- **Ballot Activation**: Control when ballots become active for voting
- **Voter Registration**: Optional registration system for controlled elections
- **Vote Casting**: Secure vote recording with optional encryption support
- **Ballot Lifecycle**: Complete state management (pending, active, ended, finalized)
- **Result Finalization**: Official result publication with winning option declaration
- **Vote Tallying**: Automatic vote counting for each option

### Data Structures
- Ballot records with comprehensive election details
- Ballot options with individual vote counts
- Voter registration tracking with voted status
- Vote records with optional encryption
- Ballot results with finalization metadata
- Voter count tracking per ballot

### Security Features
- Owner-only ballot management operations
- Prevention of double voting through registration checks
- Time-bound voting enforcement (start and end times)
- Registration requirement validation
- Status-based access control
- Immutable vote records on blockchain
- Option validation preventing invalid votes

## Contract Details

**Contract Name**: `ballot-manager`
**Lines of Code**: 381
**Language**: Clarity

### Public Functions
1. `create-ballot` - Create new voting ballot with configuration
2. `add-ballot-option` - Add voting options to ballot
3. `activate-ballot` - Activate ballot for voting
4. `register-voter` - Register voter for ballot
5. `cast-vote` - Cast vote with optional encryption
6. `end-ballot` - End voting period
7. `finalize-results` - Publish official results

### Read-Only Functions
1. `get-ballot` - Retrieve ballot information
2. `get-ballot-option` - Get specific option details
3. `get-voter-registration` - Check registration status
4. `get-vote` - Retrieve voter's vote record
5. `get-ballot-results` - Get finalized results
6. `get-total-registered-voters` - Count registered voters
7. `get-total-ballots-created` - Get total ballot count
8. `get-current-ballot-id` - Get current ID counter
9. `check-has-voted` - Verify if voter has voted
10. `check-is-registered` - Verify voter registration

## Testing

Contract passes `clarinet check` with no errors. All syntax is valid and ready for deployment.

## Technical Notes

- Uses `stacks-block-height` for timestamp tracking and time-bound voting
- Implements multi-stage ballot lifecycle (pending → active → ended → finalized)
- Optional encryption support for privacy-preserving votes
- Flexible registration system (can be required or open)
- Automatic vote tallying on each cast vote
- Owner-based access control for ballot management
- No cross-contract calls or trait implementations (standalone contract)
- Comprehensive error codes for all failure scenarios

## Election Integrity Features

This contract ensures election integrity through:
- **Tamper-Proof Records**: All votes immutably stored on blockchain
- **Double-Vote Prevention**: Registration system tracks voting status
- **Time Enforcement**: Votes only accepted during valid periods
- **Transparent Counting**: Vote tallies publicly verifiable
- **Owner Controls**: Only ballot creators can manage their ballots
- **Audit Trail**: Complete record of all election activities

## Privacy Features

- Optional encrypted vote storage
- Voter choice protection through encryption
- Registration tracking separate from vote details
- Privacy-preserving result publication

## Use Cases

- Government and municipal elections
- Corporate shareholder voting
- DAO governance decisions
- Community polls and referendums
- Student government elections
- Labor union voting
- Any democratic decision-making process requiring transparency and security

## Workflow

1. **Setup**: Create ballot with options and time parameters
2. **Configuration**: Add all voting options to ballot
3. **Activation**: Activate ballot for voting
4. **Registration** (optional): Voters register if required
5. **Voting**: Voters cast encrypted or open votes
6. **Completion**: Ballot owner ends voting period
7. **Finalization**: Results officially published with winning option
