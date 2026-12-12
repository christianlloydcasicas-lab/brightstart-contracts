// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/BrightStartRoleRegistry.sol";
import "../src/BrightStartAttestationVerifier.sol";
import "../src/BrightStartVault.sol";

contract DeployBrightStart is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address easRegistryAddress = vm.envAddress("EAS_REGISTRY_BASE_SEPOLIA");
        address paymasterAddress = vm.envAddress("PAYMASTER_ADDRESS");
        bytes32 schemaUID = vm.envBytes32("MILESTONE_SCHEMA_UID");

        vm.startBroadcast(deployerPrivateKey);

        // 1. Deploy RoleRegistry
        BrightStartRoleRegistry registry = new BrightStartRoleRegistry(vm.addr(deployerPrivateKey));
        console.log("BrightStartRoleRegistry deployed at:", address(registry));

        // 2. Deploy AttestationVerifier
        BrightStartAttestationVerifier verifier = new BrightStartAttestationVerifier(
            easRegistryAddress,
            address(registry),
            schemaUID
        );
        console.log("BrightStartAttestationVerifier deployed at:", address(verifier));

        // 3. Deploy Escrow Vault
        BrightStartVault vault = new BrightStartVault(address(verifier), paymasterAddress);
        console.log("BrightStartVault deployed at:", address(vault));

        vm.stopBroadcast();
    }
}
