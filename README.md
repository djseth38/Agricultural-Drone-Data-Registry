# 🚁 Agricultural Drone Data Registry (DroneLog)

A decentralized blockchain registry for agricultural drone data that provides transparent crop analysis and secure data sharing on the Stacks blockchain.

## 🌟 Features

- **Operator Registration**: Register drone operators with licenses and credentials
- **Flight Logging**: Record detailed drone flight data including location, crop type, and conditions
- **Crop Analysis**: Store comprehensive crop analysis data (NDVI, moisture, pest detection, yield estimates)
- **Data Monetization**: Operators can sell access to their data or make it publicly available
- **Verification System**: Contract owner can verify authentic flight data
- **Access Control**: Secure data access with payment requirements for private data

## 🏗️ Contract Architecture

### Data Structures

- **Operators**: Registered drone operators with licenses and activity status
- **Flights**: Individual drone flight records with location, crop, and environmental data
- **Crop Analysis**: Detailed agricultural analysis including NDVI values, pest detection, and recommendations
- **Data Access**: Purchase history for private data access

### Key Functions

#### 🔧 Administrative Functions
- `register-operator(name, license)` - Register as a drone operator
- `update-operator-status(operator-id, active)` - Update operator status
- `pause-contract()` / `unpause-contract()` - Emergency controls (owner only)

#### ✈️ Flight Management
- `log-flight(drone-id, latitude, longitude, altitude, duration, crop-type, field-size, weather-conditions, data-hash, public-access)` - Record a drone flight
- `add-crop-analysis(flight-id, ndvi-average, ndvi-min, ndvi-max, moisture-level, pest-detected, disease-detected, growth-stage, yield-estimate, recommendations, confidence-score)` - Add analysis data
- `verify-flight(flight-id)` - Verify flight authenticity (owner only)

#### 💰 Data Monetization
- `purchase-flight-data(flight-id)` - Purchase access to private flight data
- `set-registration-fee(new-fee)` - Update operator registration fee (owner only)
- `set-data-access-fee(new-fee)` - Update data access fee (owner only)

#### 📊 Read-Only Functions
- `get-contract-info()` - Get contract statistics and configuration
- `get-operator(operator-id)` - Get operator details
- `get-flight(flight-id)` - Get flight data (requires access)
- `get-crop-analysis(flight-id)` - Get analysis data (requires access)
- `get-public-flight-data(flight-id)` - Get public flight data only
- `has-data-access(buyer, flight-id)` - Check data access permissions

## 🚀 Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet with STX tokens
- Basic understanding of Clarity smart contracts

### Installation

1. Clone the repository:
```bash
git clone https://github.com/djseth38/Agricultural-Drone-Data-Registry.git
cd Agricultural-Drone-Data-Registry
```

2. Check contract syntax:
```bash
clarinet check
```

3. Run tests:
```bash
clarinet test
```

### Usage Examples

#### Register as an Operator
```clarity
(contract-call? .DroneLog register-operator "FarmTech Solutions" "LICENSE123")
```

#### Log a Flight
```clarity
(contract-call? .DroneLog log-flight 
    "DRONE001" 
    40743000 ;; latitude (scaled)
    -73935000 ;; longitude (scaled)
    u120 ;; altitude in meters
    u3600 ;; duration in seconds
    "corn" 
    u50000 ;; field size in sq meters
    "clear-sunny-15mph-wind" 
    0x1234567890abcdef ;; data hash
    true ;; public access
)
```

#### Add Crop Analysis
```clarity
(contract-call? .DroneLog add-crop-analysis
    u1 ;; flight-id
    u75 ;; ndvi average (scaled)
    u60 ;; ndvi min
    u85 ;; ndvi max
    u45 ;; moisture level percentage
    false ;; pest detected
    false ;; disease detected
    "vegetative-growth"
    u8500 ;; yield estimate kg/hectare
    "Crop shows healthy growth, consider nitrogen application in 2 weeks"
    u92 ;; confidence score
)
```

#### Purchase Data Access
```clarity
(contract-call? .DroneLog purchase-flight-data u1)
```

## 💡 Use Cases

- **🌾 Farmers**: Access verified crop analysis data from multiple drone operators
- **🚁 Drone Services**: Monetize agricultural data while maintaining data ownership
- **🔬 Researchers**: Access aggregated agricultural data for crop research
- **🏢 Insurance**: Verify crop conditions for agricultural insurance claims
- **📊 Analytics**: Build agricultural insights from transparent, verified data

## 🔒 Security Features

- Operator authentication and licensing
- Data hash verification for integrity
- Access control for private data
- Emergency pause functionality
- Payment verification for data access

## 📈 Economics

- **Registration Fee**: 1 STX (configurable)
- **Data Access Fee**: 0.5 STX (configurable)
- Revenue sharing directly to data producers
- No platform fees for public data

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

## 📄 License

MIT License - See LICENSE file for details

## 🆘 Support

For questions or support, please open an issue on GitHub or contact the development team.

---

*Built with ❤️ on Stacks blockchain for the future of transparent agriculture*
