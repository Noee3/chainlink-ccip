import { encodeAbiParameters, parseAbiParameters, Address } from 'viem';


export function encodeCCIPData(userAddress: string, amount: bigint): string {
    return encodeAbiParameters(
        parseAbiParameters('address, uint256'),
        [userAddress as Address, amount]
    );
}

export function encodeCCIPSender(userAddress: string): string {
    return encodeAbiParameters(
        parseAbiParameters('address'),
        [userAddress as Address]
    );
}