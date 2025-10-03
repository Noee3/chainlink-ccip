import { createPublicClient, http, custom } from "viem";
import { generatePrivateKey, privateKeyToAccount } from 'viem/accounts'

import { baseSepolia } from 'viem/chains';
import * as dotenv from 'dotenv';
import * as path from 'path';

dotenv.config({ path: path.join(__dirname, '../.env') });
const { BASE_SEPOLIA_RPC_URL } = process.env;


const privateKey = generatePrivateKey();
export const account = privateKeyToAccount(privateKey)

export const client = createPublicClient({
    chain: baseSepolia,
    transport: http(BASE_SEPOLIA_RPC_URL),
});


