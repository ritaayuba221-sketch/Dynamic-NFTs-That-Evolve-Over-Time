# 🌱 Dynamic NFTs That Evolve Over Time

> **Artwork that grows and transforms with each passing block** ⏰

A Clarity smart contract that creates NFTs which automatically evolve based on Stacks blockchain block height. Watch your digital artwork transform from a tiny seed 🌰 into an ancient mystical tree 🌳✨ over time!

## 🎯 Features

- **🔄 Automatic Evolution**: NFTs change appearance based on block height progression
- **🎨 5 Evolution Stages**: From Seed → Sprout → Sapling → Tree → Ancient
- **📈 Progressive Rarity**: Later stages require exponentially more blocks
- **🔐 Owner-Only Evolution**: Only token owners can trigger evolution
- **📊 Evolution Tracking**: Monitor progress and time until next evolution

## 🌟 Evolution Timeline

| Stage | 🏷️ Name | ⏱️ Blocks Required | 🖼️ Appearance |
|-------|---------|-------------------|---------------|
| 1 | 🌰 Seed | 0 | Initial mint stage |
| 2 | 🌱 Sprout | 1,000 | First leaves emerging |
| 3 | 🌿 Sapling | 5,000 | Young growing tree |
| 4 | 🌳 Tree | 10,000 | Mature full tree |
| 5 | 🏛️ Ancient | 25,000+ | Mystical ancient tree |

## 🚀 Usage

### Minting a New NFT
```clarity
(contract-call? .Dynamic-NFTs-That-Evolve-Over-Time mint-nft 
  'SP1234567890ABCDEF 
  "My Growing Tree" 
  "A tree that grows over time")
```

### Evolving Your NFT
```clarity
(contract-call? .Dynamic-NFTs-That-Evolve-Over-Time evolve-nft u1)
```

### Checking Evolution Status
```clarity
(contract-call? .Dynamic-NFTs-That-Evolve-Over-Time get-evolution-info u1)
```

### Getting Blocks Until Next Evolution
```clarity
(contract-call? .Dynamic-NFTs-That-Evolve-Over-Time get-blocks-until-evolution u1)
```

### Transferring NFT
```clarity
(contract-call? .Dynamic-NFTs-That-Evolve-Over-Time transfer 
  u1 
  tx-sender 
  'SP1234567890ABCDEF)
```

## 📝 Contract Functions

### Public Functions
- `mint-nft` - Mint a new evolving NFT
- `evolve-nft` - Trigger evolution if eligible
- `transfer` - Transfer NFT to another address
- `set-base-uri` - Set base URI for metadata (owner only)
- `set-evolution-stage` - Configure evolution stages (owner only)

### Read-Only Functions
- `get-token-metadata` - Get complete token information
- `get-evolution-info` - Check evolution status and eligibility
- `get-blocks-until-evolution` - Blocks remaining until next stage
- `get-last-token-id` - Latest minted token ID
- `get-owner` - Get token owner
- `get-token-uri` - Get token metadata URI

## 🛠️ Development

### Prerequisites
- Clarinet installed
- Stacks wallet for testing

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## 🎨 Customization

The contract supports customizable evolution stages. Contract owners can:
- Define new evolution stages
- Set custom block requirements
- Update artwork URLs
- Modify stage descriptions

## ⚡ Technical Details

- **Blockchain**: Stacks
- **Language**: Clarity
- **NFT Standard**: SIP-009 compatible
- **Evolution Trigger**: Manual (owner-initiated)
- **Block Height**: Uses `stacks-block-height` for time tracking

## 🔒 Security Features

- Owner-only administrative functions
- Token ownership validation
- Evolution eligibility checks
- Safe transfer mechanisms

## 📜 License

MIT License - Feel free to use and modify!

---

*Let your NFTs grow with time! 🌱➡️🌳*
