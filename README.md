# ShipProof

**Get paid safely, with a receipt.** A client locks the payment in escrow, the freelancer delivers and submits a fingerprint of the work, and the money is released on-chain with a receipt both sides can verify. Testnet prototype only.

- **Live app:** https://shipproof-xi.vercel.app
- **Demo video (2 min):** ADD_VIDEO_LINK
- **Slides:** ADD_SLIDES_LINK
- **Network:** Polygon Amoy testnet (chain ID 80002)

| Contract | Address |
|---|---|
| ShipProofEscrow | [`0x96aDf394A94595f8df667bb849F3B688D7937D71`](https://amoy.polygonscan.com/address/0x96aDf394A94595f8df667bb849F3B688D7937D71) |
| MockUSDC (test token) | [`0x6D3eA675a45681CDDAd0d193FaAd0DdC39C59b63`](https://amoy.polygonscan.com/address/0x6D3eA675a45681CDDAd0d193FaAd0DdC39C59b63) |

> Test tokens only. The contracts are not audited. Never use a wallet that holds real money.

## How a deal works

1. **Create:** the client names a freelancer and an arbiter, sets the payment, a delivery deadline and a review window.
2. **Lock funds:** the client moves the payment into escrow.
3. **Submit work:** the freelancer picks the finished file. Only its hash (fingerprint) goes on-chain, so the work stays private. The freelancer sends the file to the client directly.
4. **Approve and pay:** the client approves within the review window and the freelancer is paid.
5. **If the client stays silent:** once the review window ends, the freelancer can claim the payment.
6. **If there is a disagreement:** the client can dispute during the review window and the arbiter decides the split. If the arbiter never acts, either side can trigger a 50/50 split after 7 days.
7. **If no work arrives by the deadline:** the client can take a refund.

Every step produces a transaction receipt on Polygonscan, shown as a "View receipt" link in the app.

## Try it (about 5 minutes)

1. Install MetaMask and add **Polygon Amoy**. Create three accounts named Client, Freelancer and Arbiter.
2. Get test POL for the accounts from a faucet (for example https://faucet.quicknode.com/polygon/amoy). Each account needs a little POL for fees.
3. Open the live app and connect the **Client** account.
4. **Client tab:** click *Get 1000 test USDC*, paste the Freelancer and Arbiter addresses, enter an amount and click *Create deal*, then *Lock funds* (two confirmations).
5. Switch MetaMask to the **Freelancer**, open the deal number, choose any file and click *Submit work*.
6. Switch back to the **Client** and click *Approve and pay*, then open the receipt.
7. To see the silent-client path, create a second deal with a 120 second review window, submit work, wait for the window to pass and click *Claim payment* as the Freelancer.

## What is built

- Escrow contract with create, fund, submit, approve, claim, dispute, arbiter split, 50/50 timeout split and refund
- Proof of delivery by file hash
- Review window with claim-after-silence
- Web app with role tabs, a progress bar, only the valid next action shown, an estimated network fee and receipt links
- Foundry tests for the contract

## Not built yet (Round 2)

Soulverse identity and credentials, multiple milestones, partial approval, gasless login.

## Why it matters for cross-border work

Freelancers working across borders often wait days for payment and lose a large share to transfer fees. Locked funds with a receipt remove the trust gap without a middleman. ADD_FEE_AND_TIME_COMPARISON_WITH_SOURCES

## Tech

Solidity (Foundry), ethers.js, a single static HTML page hosted on Vercel.

## Run it yourself

Run the contract tests:

    forge test -vv

Deploy to Polygon Amoy with a new wallet that holds only faucet POL:

    cast wallet import shipproof --interactive
    forge create src/MockUSDC.sol:MockUSDC --rpc-url https://polygon-amoy-bor-rpc.publicnode.com --account shipproof --broadcast --priority-gas-price 30gwei --gas-price 60gwei
    forge create src/ShipProofEscrow.sol:ShipProofEscrow --rpc-url https://polygon-amoy-bor-rpc.publicnode.com --account shipproof --broadcast --priority-gas-price 30gwei --gas-price 60gwei --constructor-args TOKEN_ADDRESS

Amoy rejects fee tips under 25 gwei, which is why the commands and the web app set a 30 gwei tip.

Put both addresses into `web/index.html` (the `ESCROW` and `TOKEN` constants), then:

    python3 -m http.server -d web 8000

Open http://localhost:8000. To host it, run `npx vercel web --prod`.

## Team

ADD_TEAM_NAMES_AND_CONTACTS
