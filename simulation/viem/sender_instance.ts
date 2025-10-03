import { client, account } from '../viem.config';
import { receiverAbi } from "../abi/receiver.abi";
import { buildCCIPMessage } from '../helpers/buildMessage';
import { Address } from 'viem';

const router = "0xD3b06cEbF099CE7DA4AcCf578aaebFDBd6e88a93"; // Router address Base Sepolia
const receiverContract = "0x"; // Receiver address Base sepolia
const senderContract = "0x"; // Sender address from Amoy
const userSource = "0x" as Address;
const amount = BigInt(40_000_000 * 1e18);

(async () => {
    try {
        const gas = await client.estimateContractGas({
            address: receiverContract,
            abi: receiverAbi,
            functionName: 'ccipReceive',
            args: buildCCIPMessage(senderContract, userSource, amount),
            account: router,
        });
        console.log("GAS", gas);

    } catch (error) {
        console.error("Sender failed:", JSON.stringify(error));
    }
})();
//158488n


