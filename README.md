# ShipProof prototype (testnet only)

## Test
    forge test -vv

## Deploy to Polygon Amoy
Use a new wallet that holds only faucet POL.

    cast wallet import shipproof --interactive
    forge create src/MockUSDC.sol:MockUSDC --rpc-url https://rpc-amoy.polygon.technology --account shipproof --broadcast
    forge create src/ShipProofEscrow.sol:ShipProofEscrow --rpc-url https://rpc-amoy.polygon.technology --account shipproof --broadcast --constructor-args TOKEN_ADDRESS

## Web page
1. Paste both addresses into web/index.html.
2. Try it locally: `python3 -m http.server -d web 8000`, then open http://localhost:8000
3. Host the web folder on Vercel (`npx vercel web`).

## Demo script (3 MetaMask accounts: client, freelancer, arbiter)
Add Amoy to MetaMask, and give each account a little faucet POL.
1. Client: Get test USDC, Create deal, Lock funds.
2. Freelancer: Submit file proof.
3. Client: Approve and pay. Open the receipt.
4. Second deal: let the 120 s window pass, then freelancer claims.

## Not built yet
Soulverse identity and credentials, multiple milestones, partial approval, gasless login.
