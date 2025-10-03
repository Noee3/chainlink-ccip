import { encodeFunctionData, hexToNumber, Address } from 'viem';
import { buildCCIPMessage } from '../helpers/buildMessage';
import { receiverAbi } from "../abi/receiver.abi";
import { client } from "../tenderly.config";

// ts-node simulate_receiver.ts

const from = "0xD3b06cEbF099CE7DA4AcCf578aaebFDBd6e88a93"; // Router address Base Sepolia
const receiverContract = "0x"; // Receiver address
const userSource = "0x" as Address;
const senderContract = "0x"; // Sender address
const amount = BigInt(40_000_000 * 1e18);



const stateDiff: any = [
    {
        "0xb5550a1596ce9363c2baf6815f9c8a235ce11111": {
            //All false, no error
            "stateDiff": {
                "0x0000000000000000000000000000000000000000000000000000000000000001": "0x0000000000000000000000000000000000000000000000000000000000000000"
            }
        }
    },
    {
        "0xb5550a1596ce9363c2baf6815f9c8a235ce11111": {
            //inError = true
            "stateDiff": {
                "0x0000000000000000000000000000000000000000000000000000000000000001": "0x0000000000000000000000000000000000000000000000000000000000000001"
            }
        }
    },
    {
        "0xb5550a1596ce9363c2baf6815f9c8a235ce11111": {
            //inCustomError = true
            "stateDiff": {
                "0x0000000000000000000000000000000000000000000000000000000000000001": "0x0000000000000000000000000000000000000000000000000000000000000100"
            }
        }

    },
    {
        "0xb5550a1596ce9363c2baf6815f9c8a235ce11111": {
            //inPanic = true
            "stateDiff": {
                "0x0000000000000000000000000000000000000000000000000000000000000001": "0x0000000000000000000000000000000000000000000000000000000000010000"
            }
        }
    },
];



/// get slot from contract : forge inspect src/CCIP/Receiver.sol:Receiver storage
(async () => {
    try {
        let maxGasCost = 0;

        for (const state of stateDiff) {
            const simulationResponse: any = await client.request({
                //@ts-ignore
                // method: "tenderly_simulateTransaction",
                method: "tenderly_estimateGas",
                params:
                    [{
                        from: from,
                        to: receiverContract,
                        data: encodeFunctionData({
                            abi: receiverAbi,
                            functionName: 'ccipReceive',
                            args: buildCCIPMessage(senderContract, userSource, amount)
                        }),
                        value: "0x0",
                        gas: "0x800000",
                    }, "latest",
                        state
                    ],
            });
            console.log("Simulation response:", simulationResponse);
            const gasUsed = hexToNumber(simulationResponse.gasUsed);
            maxGasCost = Math.max(maxGasCost, gasUsed);
            console.log("Simulation response:", gasUsed);
            console.log("Max gas cost:", maxGasCost);
        }
        console.log("GasLimit to set :", maxGasCost * 1.2);
        console.log("Rounded GasLimit to set :", Math.ceil(maxGasCost * 1.2 / 10000) * 10000);
    } catch (error) {
        console.error("Simulation failed:", JSON.stringify(error));
    }
})();

