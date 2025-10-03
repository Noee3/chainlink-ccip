import { Address } from 'viem';
import { encodeCCIPData, encodeCCIPSender } from '../helpers/encodeData';

export function buildCCIPMessage(
    senderContract: string, userSource: Address, amount: bigint
) {
    return [{
        "messageId": "0xac0db79e1d570bc2c87689d00398c70a74d55a86d9ac23b203b3ff2da1706e82",
        "sourceChainSelector": "16281711391670634445", // AMOY
        "sender": encodeCCIPSender(senderContract),
        "data": encodeCCIPData(userSource, amount),
        "destTokenAmounts": []
    }];
}

