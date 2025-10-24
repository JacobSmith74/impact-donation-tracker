## Overview

This PR introduces the core smart contracts for the Impact Donation Tracker platform - a transparent charitable giving system built on Stacks blockchain. The implementation provides comprehensive functionality for donation management, fund tracking, impact verification, and charity accountability.

## Smart Contracts

### donation-router.clar

Manages the complete donation lifecycle with the following capabilities:

**Charity Management**
- Register verified nonprofit organizations with cause categories and geographic regions
- Track charity wallet addresses and total funds received
- Deactivate charities when necessary

**Donation Processing**
- Accept donations with multiple payment methods
- Generate tax receipts for all contributions
- Route funds directly to verified charity wallets
- Support for employer matching programs with configurable ratios

**Donor-Advised Funds**
- Create personal donor funds with initial deposits
- Issue grants to charities over time
- Track grant history and remaining balances

**Recurring Donations**
- Set up automated donation schedules with custom frequencies
- Process recurring payments based on block height milestones
- Cancel subscriptions at any time
- Maintain payment history for each recurring setup

**Employer Matching**
- Create matching programs with custom ratios and caps
- Track employee match totals per program
- Prevent duplicate matching on the same donation
- Calculate match amounts as percentage of employee contributions

**Donor Preferences**
- Store preferred causes and geographic regions
- Enable auto-allocation based on preferences
- Support up to 5 preferred categories

### impact-verifier.clar

Tracks fund deployment and verifies charitable impact with these features:

**Fund Deployment Tracking**
- Record charity fund allocations to specific programs
- Track milestone status (initiated, in-progress, completed)
- Count beneficiaries served per deployment
- Verify deployments through authorized auditors

**Program Outcome Verification**
- Compare stated objectives against actual outcomes
- Calculate success rates for programs
- Record third-party verifier credentials
- Link outcomes to specific charities and programs

**Impact Metrics**
- Track cost-per-impact for different intervention types
- Measure total beneficiaries helped
- Update metrics periodically (365 block measurement periods)
- Support various impact types (meals, education, healthcare, etc.)

**Donor Dashboards**
- Personalized impact tracking per donor and charity
- Aggregate total donations and verified impact
- Track beneficiaries helped through contributions
- Timestamp last impact updates

**Charity Ratings**
- Calculate effectiveness scores based on multiple factors
- Track overhead ratios and outcome achievement rates
- Count total audits and failures
- Compute overall charity scores with weighted metrics (40% effectiveness, 30% overhead, 30% outcomes)

**Auditing System**
- Authorize independent auditors
- Conduct audits with detailed findings
- Record audit results and severity levels
- Update charity ratings based on audit outcomes
- Track auditor performance and completion counts

**Misuse Detection**
- Report suspicious activity with severity ratings (1-5)
- Track alert types and descriptions
- Enable community reporting
- Allow contract owner to resolve alerts

**Beneficiary Communications**
- Store message hashes for privacy-preserving communication
- Link donors to charities through verified channels
- Timestamp all communications
- Require auditor verification for authenticity

## Technical Implementation

**Data Structures**
- Comprehensive maps for donations, charities, funds, recurring schedules, programs, audits, and alerts
- Efficient indexing with auto-incrementing counters
- Optional types for flexible data modeling

**Access Control**
- Contract owner privileges for critical operations
- Authorized auditor system for verification tasks
- Donor-specific permissions for fund management
- Charity verification requirements for fund reception

**Error Handling**
- Descriptive error codes for all failure cases
- Input validation on all public functions
- Balance checks before transfers
- Status verification (active/inactive, verified/unverified)

**Read-Only Functions**
- Efficient data retrieval without state modification
- Support for dashboards and reporting
- Counter access for UI pagination

## Testing

Both contracts pass `clarinet check` with clean syntax validation. The contracts use proper Clarity idioms:
- STX transfers for fund movement
- Map-based state management
- Block height for timing mechanisms
- Principal types for identity management

## Configuration

Updated `Clarinet.toml` with both contract definitions and proper naming conventions.

## Lines of Code

- **donation-router.clar**: 429 lines
- **impact-verifier.clar**: 485 lines
- **Total**: 914 lines of Clarity smart contract code

## Next Steps

Future enhancements could include:
- Integration with external price oracles for multi-currency support
- Cross-contract communication between router and verifier
- NFT-based impact certificates for donors
- Governance mechanisms for community-driven charity verification
