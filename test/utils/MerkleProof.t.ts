import { keccak256, encodeAbiParameters, type Address } from 'viem';
import { MerkleTree } from 'merkletreejs';


const whitelistedAddresses: Address[] = [
    "0x1D96F2f6BeF1202E4Ce1Ff6Dad0c2CB002861d3e" as Address, //bob
    "0xa959355654849CbEAbBf65235f8235833b9e031D" as Address, //eve
];

function createSolidityLeaf(address: Address): `0x${string}` {
    const firstHash = keccak256(encodeAbiParameters([{ type: 'address' }], [address]));
    const leaf = keccak256(firstHash);

    return leaf;
}

function createMerkleTree(addresses: Address[]) {
    const leaves = addresses.map(addr => createSolidityLeaf(addr));

    const tree = new MerkleTree(leaves, keccak256, {
        sortPairs: true,
        hashLeaves: false
    });

    return { tree, leaves };
}

function main() {
    const { tree } = createMerkleTree(whitelistedAddresses);

    const root = `0x${tree.getRoot().toString('hex')}` as `0x${string}`;
    console.log("Merkle Root :", root);

    const targetAddress = whitelistedAddresses[0];
    const targetLeaf = createSolidityLeaf(targetAddress);
    const proof = tree.getHexProof(targetLeaf) as `0x${string}`[];

    console.log("Proof for", targetAddress, ":");
    console.log(proof);

    const isValid = tree.verify(proof, targetLeaf, root);
    console.log("Proof valid:", isValid);

    // Debug
    console.log("\n=== DEBUG LEAVES ===");
    whitelistedAddresses.forEach((addr, i) => {
        const leaf = createSolidityLeaf(addr);
        console.log(`Leaf ${i} (${addr}): ${leaf}`);
    });
}

main();