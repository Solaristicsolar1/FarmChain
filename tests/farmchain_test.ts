import { Clarinet, Tx, Chain, Account, types } from 'https://deno.land/x/clarinet@v1.0.0/index.ts';
import { assertEquals } from 'https://deno.land/std@0.90.0/testing/asserts.ts';

Clarinet.test({
    name: "Can add a new crop block to the chain",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const deployer = accounts.get('deployer')!;
        
        let block = chain.mineBlock([
            Tx.contractCall('farmchain', 'add-block', [
                types.ascii("John Farmer"),
                types.ascii("Tomatoes"),
                types.uint(500),
                types.uint(250) // 2.50 STX per unit (in micro-STX)
            ], deployer.address)
        ]);
        
        // Check that the transaction was successful
        assertEquals(block.receipts.length, 1);
        assertEquals(block.receipts[0].result.expectOk(), types.uint(1));
        
        // Verify the block was stored correctly
        let getBlock = chain.callReadOnlyFn('farmchain', 'get-block', [types.uint(1)], deployer.address);
        const blockData = getBlock.result.expectOk().expectTuple();
        
        assertEquals(blockData['farmer-name'], types.ascii("John Farmer"));
        assertEquals(blockData['crop-type'], types.ascii("Tomatoes"));
        assertEquals(blockData['quantity'], types.uint(500));
        assertEquals(blockData['price-per-unit'], types.uint(250));
    },
});

Clarinet.test({
    name: "Can add multiple blocks and verify chain length",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const deployer = accounts.get('deployer')!;
        
        // Add first block
        let block1 = chain.mineBlock([
            Tx.contractCall('farmchain', 'add-block', [
                types.ascii("Alice Farm"),
                types.ascii("Corn"),
                types.uint(1000),
                types.uint(120)
            ], deployer.address)
        ]);
        
        // Add second block
        let block2 = chain.mineBlock([
            Tx.contractCall('farmchain', 'add-block', [
                types.ascii("Bob Ranch"),
                types.ascii("Wheat"),
                types.uint(2000),
                types.uint(80)
            ], deployer.address)
        ]);
        
        // Add third block
        let block3 = chain.mineBlock([
            Tx.contractCall('farmchain', 'add-block', [
                types.ascii("Carol Fields"),
                types.ascii("Carrots"),
                types.uint(300),
                types.uint(180)
            ], deployer.address)
        ]);
        
        // Verify all transactions were successful
        assertEquals(block1.receipts[0].result.expectOk(), types.uint(1));
        assertEquals(block2.receipts[0].result.expectOk(), types.uint(2));
        assertEquals(block3.receipts[0].result.expectOk(), types.uint(3));
        
        // Check chain length
        let chainLength = chain.callReadOnlyFn('farmchain', 'get-chain-length', [], deployer.address);
        assertEquals(chainLength.result.expectOk(), types.uint(3));
    },
});

Clarinet.test({
    name: "Can retrieve specific blocks by ID",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const deployer = accounts.get('deployer')!;
        
        // Add a test block
        chain.mineBlock([
            Tx.contractCall('farmchain', 'add-block', [
                types.ascii("Test Farmer"),
                types.ascii("Potatoes"),
                types.uint(750),
                types.uint(150)
            ], deployer.address)
        ]);
        
        // Retrieve the block
        let getBlock = chain.callReadOnlyFn('farmchain', 'get-block', [types.uint(1)], deployer.address);
        const blockData = getBlock.result.expectOk().expectTuple();
        
        assertEquals(blockData['farmer-name'], types.ascii("Test Farmer"));
        assertEquals(blockData['crop-type'], types.ascii("Potatoes"));
        assertEquals(blockData['quantity'], types.uint(750));
        assertEquals(blockData['price-per-unit'], types.uint(150));
        
        // Try to get non-existent block
        let getNonExistent = chain.callReadOnlyFn('farmchain', 'get-block', [types.uint(999)], deployer.address);
        getNonExistent.result.expectErr(types.uint(404));
    },
});

Clarinet.test({
    name: "Validates input parameters",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const deployer = accounts.get('deployer')!;
        
        // Try to add block with empty farmer name
        let block1 = chain.mineBlock([
            Tx.contractCall('farmchain', 'add-block', [
                types.ascii(""),
                types.ascii("Tomatoes"),
                types.uint(500),
                types.uint(250)
            ], deployer.address)
        ]);
        
        // Should fail with invalid input error
        assertEquals(block1.receipts[0].result.expectErr(), types.uint(400));
        
        // Try to add block with zero quantity
        let block2 = chain.mineBlock([
            Tx.contractCall('farmchain', 'add-block', [
                types.ascii("John Farmer"),
                types.ascii("Tomatoes"),
                types.uint(0),
                types.uint(250)
            ], deployer.address)
        ]);
        
        // Should fail with invalid input error
        assertEquals(block2.receipts[0].result.expectErr(), types.uint(400));
    },
});

Clarinet.test({
    name: "Can calculate block value",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const deployer = accounts.get('deployer')!;
        
        // Add a test block
        chain.mineBlock([
            Tx.contractCall('farmchain', 'add-block', [
                types.ascii("Value Farmer"),
                types.ascii("Apples"),
                types.uint(100),
                types.uint(300) // 3.00 STX per unit
            ], deployer.address)
        ]);
        
        // Calculate block value (100 * 300 = 30000)
        let blockValue = chain.callReadOnlyFn('farmchain', 'get-block-value', [types.uint(1)], deployer.address);
        assertEquals(blockValue.result.expectOk(), types.uint(30000));
    },
});
