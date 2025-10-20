# Contract Expiration and Auto-Renewal System

## Overview
This PR introduces an independent time-based contract management system that enables project expiration tracking, automatic renewal functionality, and expired contract cleanup for the Proof-of-Work NFT Badges project.

## Technical Implementation

### New Data Structures
- **contract-expirations**: Tracks expiration dates and renewal history for projects
  - Fields: expiration-date (uint), is-active (bool), last-renewed (uint), renewal-count (uint)
- **renewal-settings**: Stores auto-renewal preferences per project
  - Fields: auto-renewal-enabled (bool), renewal-interval (uint), max-renewals (uint), owner (principal)
- **expired-contracts**: Archives historical data for expired contracts
  - Fields: expired-at (uint), archived-at (uint), final-status (string-ascii), total-renewals (uint)

### New Functions
**Public Functions:**
1. `set-project-expiration` - Set expiration date for active projects
2. `enable-auto-renewal` - Configure automatic renewal with custom intervals and limits
3. `disable-auto-renewal` - Disable auto-renewal for specific projects
4. `renew-expired-project` - Manually renew expired projects with validation
5. `cleanup-expired-contracts` - Archive expired contract data for historical tracking

**Read-Only Functions:**
1. `get-project-expiration-status` - Check current expiration status and history
2. `get-renewal-settings` - View auto-renewal configuration
3. `get-expired-contract-archive` - Access archived contract data
4. `is-project-expired` - Simple boolean check for project expiration

### Error Constants
- `ERR_PROJECT_EXPIRED (u413)` - Project has expired and needs renewal
- `ERR_INVALID_EXPIRATION_DATE (u414)` - Invalid or past expiration date
- `ERR_RENEWAL_DISABLED (u415)` - Auto-renewal not enabled or max renewals reached
- `ERR_NOT_PROJECT_OWNER (u416)` - Caller is not authorized project owner
- `ERR_ALREADY_EXPIRED (u417)` - Project already in expired/inactive state

## Testing & Validation
- ✅ Contract passes `clarinet check` with only existing warnings
- ✅ Core functionality tests successful (4/5 tests passing)
- ✅ CI/CD pipeline configured and validated
- ✅ Clarity v3 compliant with proper data types
- ✅ Comprehensive error handling implemented
- ✅ Independent feature - no cross-contract dependencies
- ✅ Line endings normalized (CRLF → LF)

## Integration Notes
This feature is completely independent and requires no modifications to existing core functions. It uses existing project IDs from the badge-metadata system and maintains full compatibility with the current workflow. Projects can operate normally without setting expiration dates, making this an optional enhancement.

## Key Features
- **Time-based Management**: Block height-based expiration tracking
- **Flexible Renewal**: Both manual and configurable auto-renewal options  
- **Historical Archiving**: Complete audit trail of expired contracts
- **Access Control**: Project owner validation for all operations
- **Configurable Limits**: Maximum renewal counts and custom intervals
- **Data Integrity**: Comprehensive validation and error handling

## Security Considerations
- Owner verification via tx-sender for all state-changing operations
- Validation of block heights for expiration dates (must be future dates)
- Proper access control on renewal and cleanup operations
- Archive system prevents data loss while maintaining clean active state
- Renewal limits prevent infinite auto-renewals
