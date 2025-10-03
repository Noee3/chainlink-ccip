export const senderAbi = [{
  "abi": [
    { "type": "constructor", "inputs": [], "stateMutability": "nonpayable" },
    { "type": "receive", "stateMutability": "payable" },
    {
      "type": "function",
      "name": "MINIMUM_BRIDGE_AMOUNT",
      "inputs": [],
      "outputs": [{ "name": "", "type": "uint256", "internalType": "uint256" }],
      "stateMutability": "view"
    },
    {
      "type": "function",
      "name": "UPGRADE_INTERFACE_VERSION",
      "inputs": [],
      "outputs": [{ "name": "", "type": "string", "internalType": "string" }],
      "stateMutability": "view"
    },
    {
      "type": "function",
      "name": "allowlistDestinationChain",
      "inputs": [
        { "name": "destinationChainSelector", "type": "uint64", "internalType": "uint64" },
        { "name": "allow", "type": "bool", "internalType": "bool" }
      ],
      "outputs": [],
      "stateMutability": "nonpayable"
    },
    {
      "type": "function",
      "name": "estimateFees",
      "inputs": [
        { "name": "destinationChainSelector", "type": "uint64", "internalType": "uint64" },
        { "name": "receiver", "type": "address", "internalType": "address" },
        { "name": "amount", "type": "uint256", "internalType": "uint256" }
      ],
      "outputs": [{ "name": "", "type": "uint256", "internalType": "uint256" }],
      "stateMutability": "view"
    },
    {
      "type": "function",
      "name": "initialize",
      "inputs": [
        { "name": "router", "type": "address", "internalType": "address" },
        { "name": "tokenToBridge", "type": "address", "internalType": "address" },
        { "name": "addressProvider", "type": "address", "internalType": "address" },
        { "name": "extraArgs", "type": "bytes", "internalType": "bytes" }
      ],
      "outputs": [],
      "stateMutability": "nonpayable"
    },
    {
      "type": "function",
      "name": "proxiableUUID",
      "inputs": [],
      "outputs": [{ "name": "", "type": "bytes32", "internalType": "bytes32" }],
      "stateMutability": "view"
    },
    {
      "type": "function",
      "name": "s_addressProvider",
      "inputs": [],
      "outputs": [{ "name": "", "type": "address", "internalType": "contract IAddressProvider" }],
      "stateMutability": "view"
    },
    {
      "type": "function",
      "name": "s_allowlistedDestinationChains",
      "inputs": [{ "name": "", "type": "uint64", "internalType": "uint64" }],
      "outputs": [{ "name": "", "type": "bool", "internalType": "bool" }],
      "stateMutability": "view"
    },
    {
      "type": "function",
      "name": "s_extraArgs",
      "inputs": [],
      "outputs": [{ "name": "", "type": "bytes", "internalType": "bytes" }],
      "stateMutability": "view"
    },
    {
      "type": "function",
      "name": "s_router",
      "inputs": [],
      "outputs": [{ "name": "", "type": "address", "internalType": "contract IRouterClient" }],
      "stateMutability": "view"
    },
    {
      "type": "function",
      "name": "s_sponsoredFees",
      "inputs": [],
      "outputs": [{ "name": "", "type": "bool", "internalType": "bool" }],
      "stateMutability": "view"
    },
    {
      "type": "function",
      "name": "s_tokenToBridge",
      "inputs": [],
      "outputs": [{ "name": "", "type": "address", "internalType": "address" }],
      "stateMutability": "view"
    },
    {
      "type": "function",
      "name": "s_whitelistedMerkleRoot",
      "inputs": [],
      "outputs": [{ "name": "", "type": "bytes32", "internalType": "bytes32" }],
      "stateMutability": "view"
    },
    {
      "type": "function",
      "name": "sendMessage",
      "inputs": [
        { "name": "destinationChainSelector", "type": "uint64", "internalType": "uint64" },
        { "name": "receiver", "type": "address", "internalType": "address" },
        { "name": "amount", "type": "uint256", "internalType": "uint256" },
        { "name": "_proof", "type": "bytes32[]", "internalType": "bytes32[]" }
      ],
      "outputs": [{ "name": "messageId", "type": "bytes32", "internalType": "bytes32" }],
      "stateMutability": "payable"
    },
    {
      "type": "function",
      "name": "setAddressProvider",
      "inputs": [{ "name": "newAddressProvider", "type": "address", "internalType": "address" }],
      "outputs": [],
      "stateMutability": "nonpayable"
    },
    {
      "type": "function",
      "name": "setExtraArgs",
      "inputs": [{ "name": "extraArgs", "type": "bytes", "internalType": "bytes" }],
      "outputs": [],
      "stateMutability": "nonpayable"
    },
    {
      "type": "function",
      "name": "setSponsoredFees",
      "inputs": [{ "name": "sponsoredFees", "type": "bool", "internalType": "bool" }],
      "outputs": [],
      "stateMutability": "nonpayable"
    },
    {
      "type": "function",
      "name": "updateWhitelistedRoot",
      "inputs": [{ "name": "newRoot", "type": "bytes32", "internalType": "bytes32" }],
      "outputs": [],
      "stateMutability": "nonpayable"
    },
    {
      "type": "function",
      "name": "upgradeToAndCall",
      "inputs": [
        { "name": "newImplementation", "type": "address", "internalType": "address" },
        { "name": "data", "type": "bytes", "internalType": "bytes" }
      ],
      "outputs": [],
      "stateMutability": "payable"
    },
    {
      "type": "function",
      "name": "withdraw",
      "inputs": [{ "name": "beneficiary", "type": "address", "internalType": "address" }],
      "outputs": [],
      "stateMutability": "nonpayable"
    },
    {
      "type": "event",
      "name": "Initialized",
      "inputs": [{ "name": "version", "type": "uint64", "indexed": false, "internalType": "uint64" }],
      "anonymous": false
    },
    {
      "type": "event",
      "name": "Sender__AddressProviderUpdated",
      "inputs": [{ "name": "newAddressProvider", "type": "address", "indexed": false, "internalType": "address" }],
      "anonymous": false
    },
    {
      "type": "event",
      "name": "Sender__DestinationChainAllowlisted",
      "inputs": [
        { "name": "destinationChainSelector", "type": "uint64", "indexed": false, "internalType": "uint64" },
        { "name": "allow", "type": "bool", "indexed": false, "internalType": "bool" }
      ],
      "anonymous": false
    },
    {
      "type": "event",
      "name": "Sender__ExtraArgsUpdated",
      "inputs": [{ "name": "", "type": "bytes", "indexed": false, "internalType": "bytes" }],
      "anonymous": false
    },
    {
      "type": "event",
      "name": "Sender__MessageSent",
      "inputs": [
        { "name": "userSource", "type": "address", "indexed": true, "internalType": "address" },
        { "name": "messageId", "type": "bytes32", "indexed": true, "internalType": "bytes32" },
        { "name": "amount", "type": "uint256", "indexed": false, "internalType": "uint256" }
      ],
      "anonymous": false
    },
    {
      "type": "event",
      "name": "Sender__SponsoredFeesUpdated",
      "inputs": [{ "name": "", "type": "bool", "indexed": false, "internalType": "bool" }],
      "anonymous": false
    },
    {
      "type": "event",
      "name": "Sender__WhitelistedRootUpdated",
      "inputs": [{ "name": "newRoot", "type": "bytes32", "indexed": false, "internalType": "bytes32" }],
      "anonymous": false
    },
    {
      "type": "event",
      "name": "Sender__Withdrawn",
      "inputs": [
        { "name": "beneficiary", "type": "address", "indexed": false, "internalType": "address" },
        { "name": "amount", "type": "uint256", "indexed": false, "internalType": "uint256" }
      ],
      "anonymous": false
    },
    {
      "type": "event",
      "name": "Upgraded",
      "inputs": [{ "name": "implementation", "type": "address", "indexed": true, "internalType": "address" }],
      "anonymous": false
    },
    { "type": "error", "name": "AddressCantBeZero", "inputs": [] },
    {
      "type": "error",
      "name": "AddressEmptyCode",
      "inputs": [{ "name": "target", "type": "address", "internalType": "address" }]
    },
    {
      "type": "error",
      "name": "AmountLessThanMin",
      "inputs": [
        { "name": "amount", "type": "uint256", "internalType": "uint256" },
        { "name": "minAmount", "type": "uint256", "internalType": "uint256" }
      ]
    },
    {
      "type": "error",
      "name": "CallerNotMaintainer",
      "inputs": [
        { "name": "role", "type": "bytes32", "internalType": "bytes32" },
        { "name": "caller", "type": "address", "internalType": "address" }
      ]
    },
    {
      "type": "error",
      "name": "ERC1967InvalidImplementation",
      "inputs": [{ "name": "implementation", "type": "address", "internalType": "address" }]
    },
    { "type": "error", "name": "ERC1967NonPayable", "inputs": [] },
    { "type": "error", "name": "FailedCall", "inputs": [] },
    {
      "type": "error",
      "name": "FailedToWithdraw",
      "inputs": [
        { "name": "to", "type": "address", "internalType": "address" },
        { "name": "amount", "type": "uint256", "internalType": "uint256" }
      ]
    },
    {
      "type": "error",
      "name": "InsufficientBalance",
      "inputs": [
        { "name": "amount", "type": "uint256", "internalType": "uint256" },
        { "name": "neededAmount", "type": "uint256", "internalType": "uint256" }
      ]
    },
    { "type": "error", "name": "InvalidInitialization", "inputs": [] },
    { "type": "error", "name": "NotInitializing", "inputs": [] },
    {
      "type": "error",
      "name": "NotWhitelisted",
      "inputs": [{ "name": "addr", "type": "address", "internalType": "address" }]
    },
    { "type": "error", "name": "NothingToWithdraw", "inputs": [] },
    {
      "type": "error",
      "name": "SafeERC20FailedOperation",
      "inputs": [{ "name": "token", "type": "address", "internalType": "address" }]
    },
    { "type": "error", "name": "Sender__ExtraArgsLengthZero", "inputs": [] },
    { "type": "error", "name": "Sender__InvalidChainSelector", "inputs": [] },
    {
      "type": "error",
      "name": "Sender__NotOperator",
      "inputs": [
        { "name": "", "type": "bytes32", "internalType": "bytes32" },
        { "name": "", "type": "address", "internalType": "address" }
      ]
    },
    {
      "type": "error",
      "name": "Sender__UnauthorizedDestinationChain",
      "inputs": [{ "name": "", "type": "uint64", "internalType": "uint64" }]
    },
    {
      "type": "error",
      "name": "Sender__UnexpectedEtherSent",
      "inputs": [
        { "name": "", "type": "address", "internalType": "address" },
        { "name": "", "type": "uint256", "internalType": "uint256" }
      ]
    },
    { "type": "error", "name": "UUPSUnauthorizedCallContext", "inputs": [] },
    {
      "type": "error",
      "name": "UUPSUnsupportedProxiableUUID",
      "inputs": [{ "name": "slot", "type": "bytes32", "internalType": "bytes32" }]
    }
  ],
}
]
