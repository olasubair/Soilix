# Soilix - Agricultural Resource Management Smart Contract

A comprehensive farm resource management system built on the Stacks blockchain that enables farmers to manage their farmlands, crops, and agricultural operations in a decentralized manner.

## 🌾 Overview

Soilix is a smart contract designed to digitize and streamline agricultural resource management. It provides farmers with tools to:

- Establish and manage farmlands
- Track crop varieties and yields
- Manage access permissions for farm workers
- Monitor harvest distribution and cooperative shares
- Maintain cultivation status and farming cycles

## ✨ Features

### 🏡 Farmland Management
- **Establish Farmlands**: Register new agricultural properties with location and naming
- **Cultivation Control**: Set farmlands to active cultivation or fallow state
- **Multi-farm Support**: Single farmer can manage up to 100 farmlands

### 🌱 Crop Management
- **Variety Tracking**: Record crop varieties with botanical names and characteristics
- **Yield Monitoring**: Track and update crop yields in real-time
- **Distribution Planning**: Set distribution shares for cooperative farming
- **Harvest History**: Maintain records of planting and harvesting cycles

### 👥 Access Control
- **Permission System**: Grant granular access to farm workers
- **Role-based Access**: Different permission levels (inspect, harvest, cultivate)
- **Worker Management**: Manage multiple workers per farmland

### 💰 Cooperative Features
- **Shared Revenue**: Configurable cooperative share (default 1.8%)
- **Distribution Management**: Track and manage harvest distribution
- **Administrative Controls**: Master account for system-wide settings

## 🏗️ Contract Architecture

### Constants
- `FARM-MASTER`: Contract deployer with administrative privileges
- Error codes for comprehensive error handling
- Cooperative share in basis points (180 = 1.8%)

### Data Variables
- `next-farmland-id`: Auto-incrementing farmland identifier
- `next-crop-id`: Auto-incrementing crop identifier
- `cooperative-share`: Configurable cooperative revenue share

### Data Maps
- `farmlands`: Core farmland information
- `farmland-crops`: Crop details per farmland
- `farmer-lands`: Farmer to farmland relationships
- `crop-catalog`: Crop variety catalog (prepared for future use)
- `farmland-access`: Worker access permissions

## 🚀 Getting Started

### Prerequisites
- Stacks blockchain development environment
- Clarity smart contract knowledge
- Stacks wallet for transactions

### Installation
1. Clone or download the FarmSteady contract
2. Deploy to Stacks testnet or mainnet
3. Initialize with desired cooperative share settings

## 🔧 Core Functions

### Public Functions

#### `establish-farmland`
```clarity
(establish-farmland (farm-name (string-ascii 64)) (location (string-ascii 256)))
```
Creates a new farmland property. Returns the unique farmland ID.

**Parameters:**
- `farm-name`: Name of the farm (max 64 characters)
- `location`: Geographic location description (max 256 characters)

**Returns:** `(ok farmland-id)` on success

#### `plant-crop-on-farmland`
```clarity
(plant-crop-on-farmland 
  (farmland-id uint) 
  (crop-variety (string-ascii 12))
  (botanical-name (string-ascii 64))
  (yield-quantity uint)
  (distribution-share uint)
)
```
Plants a new crop on specified farmland.

**Parameters:**
- `farmland-id`: Target farmland ID
- `crop-variety`: Crop variety code (max 12 characters)
- `botanical-name`: Scientific name (max 64 characters)
- `yield-quantity`: Expected/actual yield amount
- `distribution-share`: Distribution percentage (in basis points, max 10000)

**Returns:** `(ok crop-id)` on success

#### `update-crop-yield`
```clarity
(update-crop-yield (farmland-id uint) (crop-id uint) (new-quantity uint))
```
Updates the yield quantity for an existing crop.

#### `remove-crop-from-farmland`
```clarity
(remove-crop-from-farmland (farmland-id uint) (crop-id uint))
```
Removes a crop from farmland and updates total harvest calculations.

#### `grant-farmland-access`
```clarity
(grant-farmland-access 
  (farmland-id uint) 
  (worker principal) 
  (can-inspect bool) 
  (can-harvest bool) 
  (can-cultivate bool)
)
```
Grants specific access permissions to a worker for a farmland.

#### `set-farmland-fallow` / `resume-cultivation`
```clarity
(set-farmland-fallow (farmland-id uint))
(resume-cultivation (farmland-id uint))
```
Controls the cultivation status of farmland.

### Read-Only Functions

#### `get-farmland`
```clarity
(get-farmland (farmland-id uint))
```
Retrieves complete farmland information.

#### `get-farmland-crop`
```clarity
(get-farmland-crop (farmland-id uint) (crop-id uint))
```
Retrieves specific crop information from a farmland.

#### `get-farmer-lands`
```clarity
(get-farmer-lands (farmer principal))
```
Returns list of farmland IDs owned by a farmer.

#### `can-access-farmland`
```clarity
(can-access-farmland (farmland-id uint) (worker principal))
```
Checks if a worker has access to inspect a specific farmland.

## 📊 Data Structures

### Farmland Structure
```clarity
{
  farmer: principal,           // Owner of the farmland
  farm-name: (string-ascii 64), // Farm name
  location: (string-ascii 256), // Geographic location
  total-harvest: uint,         // Total yield across all crops
  planted-at: uint,           // Block height when established
  is-cultivated: bool         // Current cultivation status
}
```

### Farmland Crop Structure
```clarity
{
  crop-variety: (string-ascii 12),    // Crop variety code
  botanical-name: (string-ascii 64),  // Scientific name
  yield-quantity: uint,               // Yield amount
  distribution-share: uint,           // Distribution percentage (basis points)
  current-worth: uint,               // Current crop value
  last-harvested: uint               // Last harvest block height
}
```

### Access Permissions Structure
```clarity
{
  can-inspect: bool,    // Permission to view farmland details
  can-harvest: bool,    // Permission to harvest crops
  can-cultivate: bool   // Permission to plant/manage crops
}
```

## 🔐 Access Control

### Permission Levels
1. **Farm Owner**: Full control over their farmlands
2. **Authorized Workers**: Granular permissions (inspect/harvest/cultivate)
3. **Farm Master**: Administrative control over cooperative settings

### Security Features
- Only farm owners can modify their farmland data
- Workers need explicit permissions for each farmland
- Administrative functions restricted to contract deployer
- Cultivation status controls prevent unauthorized crop management

## ❌ Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u300 | `ERR-MASTER-ONLY` | Function restricted to farm master |
| u301 | `ERR-ACCESS-DENIED` | Insufficient permissions |
| u302 | `ERR-FARMLAND-NOT-FOUND` | Farmland ID doesn't exist |
| u303 | `ERR-CROP-NOT-FOUND` | Crop ID doesn't exist |
| u304 | `ERR-INSUFFICIENT-YIELD` | Not enough yield for operation |
| u305 | `ERR-INVALID-HARVEST` | Invalid harvest parameters |
| u306 | `ERR-FARMLAND-EXISTS` | Farmland already exists |
| u307 | `ERR-INVALID-DISTRIBUTION` | Invalid distribution percentage |
| u308 | `ERR-CROP-EXISTS` | Crop already exists |

## 💡 Usage Examples

### Establishing a New Farm
```clarity
;; Create a new farmland
(establish-farmland "Sunny Acres Farm" "Northern Valley, Grid Ref: 123.456")
;; Returns: (ok u1)
```

### Planting Crops
```clarity
;; Plant tomatoes on farmland #1
(plant-crop-on-farmland u1 "TOMATO-001" "Solanum lycopersicum" u1000 u500)
;; Expects 1000 units yield with 5% distribution share
;; Returns: (ok u1)
```

### Granting Worker Access
```clarity
;; Give harvest permissions to a worker
(grant-farmland-access u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 true true false)
;; Worker can inspect and harvest, but not cultivate
```

### Setting Fallow Period
```clarity
;; Set farmland to fallow for soil recovery
(set-farmland-fallow u1)

;; Resume cultivation when ready
(resume-cultivation u1)
```

## 🚀 Deployment

### Testnet Deployment
1. Configure Stacks CLI with testnet settings
2. Deploy contract to testnet
3. Test all functions with sample data
4. Verify access controls and error handling

### Mainnet Deployment
1. Audit smart contract code
2. Test thoroughly on testnet
3. Deploy to Stacks mainnet
4. Initialize cooperative share settings

### Environment Variables
- `STACKS_NETWORK`: Network selection (testnet/mainnet)
- `PRIVATE_KEY`: Deployer private key
- `CONTRACT_NAME`: FarmSteady contract identifier

## 📈 Future Enhancements

### Planned Features
- **Crop Catalog Integration**: Full crop variety database
- **Weather Oracle Integration**: Real-time weather data
- **Market Price Tracking**: Crop price monitoring
- **Insurance Claims**: Automated crop insurance
- **Carbon Credit Tracking**: Environmental impact monitoring
- **Supply Chain Integration**: Farm-to-table traceability

### Potential Integrations
- IoT sensor data for automated yield updates
- Satellite imagery for farmland monitoring
- Marketplace for crop trading
- Financial services for farm loans and insurance

## 🤝 Contributing

### Development Guidelines
1. Follow Clarity smart contract best practices
2. Include comprehensive tests for new features
3. Document all functions and data structures
4. Maintain backward compatibility where possible

### Code Style
- Use clear, descriptive variable names
- Include inline comments for complex logic
- Follow consistent error handling patterns
- Optimize for gas efficiency

### Testing
- Unit tests for all public functions
- Integration tests for complex workflows
- Edge case testing for error conditions
- Performance testing for large datasets