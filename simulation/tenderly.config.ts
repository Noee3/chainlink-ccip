import { defineChain, createPublicClient, http, } from "viem";
import * as dotenv from 'dotenv';
import * as path from 'path';

dotenv.config({ path: path.join(__dirname, '../.env') });
const { VIRTUAL_BASE_RPC_URL, TENDERLY_EXPLORER_URL, TENDERLY_VIRTUAL_CHAIN_ID } = process.env;


const virtualBase = defineChain({
    id: TENDERLY_VIRTUAL_CHAIN_ID! as unknown as number,
    name: "Virtual Base",
    nativeCurrency: { name: "vEther", symbol: "VETH", decimals: 18 },
    rpcUrls: {
        default: { http: [VIRTUAL_BASE_RPC_URL!] },
    },
    blockExplorers: {
        default: {
            name: "Tenderly Explorer",
            url: TENDERLY_EXPLORER_URL!,
        },
    },
});

export const client = createPublicClient({
    chain: virtualBase,
    transport: http(virtualBase.rpcUrls.default.http[0]),
});


