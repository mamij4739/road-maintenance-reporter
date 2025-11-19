
A blockchain-based incentive system for reporting and verifying road damage. Citizens earn tokens by submitting verifiable reports of potholes, cracks, and other infrastructure issues. Validators confirm the legitimacy of reports, and authorities can track and prioritize repairs based on community input.

## System Overview

This smart contract provides:
- **Citizen Reporting**: Users submit geotagged road damage reports with descriptions and severity levels
- **Token Rewards**: Verified reports earn STX tokens based on damage severity and accuracy
- **Validation System**: Community validators stake tokens to review and verify reports
- **Authority Dashboard**: Government entities can view, prioritize, and mark issues as resolved
- **Reputation Tracking**: Both reporters and validators build reputation scores
- **Anti-Spam Protection**: Duplicate report prevention and penalty system for false reports

## Key Features

### For Citizens
- Submit detailed damage reports with location coordinates
- Earn tokens for verified reports (10-100 STX based on severity)
- Build reputation through accurate reporting
- View report history and earnings

### For Validators
- Stake tokens to become a validator (minimum 500 STX)
- Review submitted reports and earn validation fees
- Build validator reputation
- Lose stake for approving false reports

### For Authorities
- Access all verified reports
- Mark issues as under repair or resolved
- Track spending and repair history
- View statistics on damage types and locations

## Contract Functions

### Reporting Functions
- `submit-report`: Create a new road damage report
- `get-report`: Retrieve report details
- `get-reporter-stats`: View reporter's history and reputation

### Validation Functions
- `register-validator`: Stake tokens to become a validator
- `validate-report`: Approve or reject a submitted report
- `get-validator-info`: View validator stats

### Authority Functions
- `mark-in-progress`: Start repair work on verified report
- `mark-resolved`: Close report after repair completion
- `get-location-reports`: View all reports for specific area

### Administrative Functions
- `update-reward-amount`: Adjust token rewards per severity level
- `pause-contract`: Emergency stop functionality

## Data Structures

### Report Status Flow
1. PENDING → Awaiting validation
2. VERIFIED → Approved by validator, reward issued
3. REJECTED → Denied by validator
4. IN_PROGRESS → Repair work underway
5. RESOLVED → Issue fixed and closed

### Severity Levels
- MINOR (1): Small cracks, surface wear
- MODERATE (2): Medium potholes, significant cracks
- SEVERE (3): Large potholes, structural damage
- CRITICAL (4): Safety hazards, urgent attention needed

## Security Features

- Duplicate report prevention (same location within 100 meters)
- Validator staking requirements
- Penalty system for false reports
- Authority role verification
- Contract pause capability
- Minimum reporting intervals to prevent spam

## Getting Started

### Prerequisites
- Clarinet CLI installed
- STX wallet for testing

### Running Tests
```bash
clarinet check
clarinet test
```

### Deployment
```bash
clarinet integrate
```

## Token Economics

- **Initial Reporter Reward**: 10-100 STX based on severity
- **Validator Stake**: 500 STX minimum
- **Validation Fee**: 5 STX per validation
- **False Report Penalty**: -50 reputation points
- **Duplicate Report Check**: 100-meter radius

## Use Cases

1. **Municipal Maintenance**: Cities can crowdsource infrastructure monitoring
2. **Emergency Response**: Critical damage reports trigger urgent repairs
3. **Budget Planning**: Historical data informs maintenance budgets
4. **Community Engagement**: Citizens actively participate in civic improvement
5. **Transparency**: Blockchain records provide auditable repair history

## Future Enhancements

- Photo/video evidence integration via IPFS
- Machine learning for automatic duplicate detection
- Multi-authority coordination for regional issues
- Seasonal adjustment of reward multipliers
- Integration with existing 311 systems

## License

MIT License
