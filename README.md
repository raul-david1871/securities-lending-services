# Securities Lending Services

A decentralized securities lending platform that enables transparent borrowing and lending of securities with automated collateral management. This Clarity smart contract handles the complete securities lending lifecycle from inventory management through settlement.

**Key Features:**
- Real-time inventory tracking with available and lent quantities
- Automated collateral validation (150% collateralization ratio)
- Recall processing for lent securities
- Settlement automation with collateral return
- Multi-party collateral balance tracking

**How It Works:**

The platform owner can add securities to the lending pool with specified quantities and lending rates. Borrowers can request securities by providing sufficient collateral, which is tracked on-chain. The owner can initiate recalls when needed, and borrowers settle loans by returning securities and reclaiming collateral. All transactions are immutable and auditable on the Stacks blockchain.
