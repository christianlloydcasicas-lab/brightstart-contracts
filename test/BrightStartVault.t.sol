// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/BrightStartRoleRegistry.sol";
import "../src/BrightStartAttestationVerifier.sol";
import "../src/BrightStartVault.sol";

contract MockEAS is IEAS {
    mapping(bytes32 => Attestation) public attestations;
    mapping(bytes32 => bool) public valid;

    function setAttestation(
        bytes32 uid,
        bytes32 schema,
        address attester,
        uint64 timestamp,
        bytes memory data
    ) external {
        attestations[uid] = Attestation({
            uid: uid,
            schema: schema,
            time: timestamp,
            expirationTime: 0,
            revocationTime: 0,
            refUID: bytes32(0),
            recipient: address(0),
            attester: attester,
            revocable: true,
            data: data
        });
        valid[uid] = true;
    }

    function getAttestation(bytes32 uid) external view returns (Attestation memory) {
        return attestations[uid];
    }

    function isAttestationValid(bytes32 uid) external view returns (bool) {
        return valid[uid];
    }
}

contract BrightStartVaultTest is Test {
    BrightStartRoleRegistry public registry;
    BrightStartAttestationVerifier public verifier;
    BrightStartVault public vault;
    MockEAS public mockEas;

    address public admin = address(1);
    address public teacher = address(2);
    address public unaccreditedUser = address(5);
    address payable public parentRecipient = payable(address(3));
    address public paymaster = address(4);

    bytes32 public schemaUID = keccak256("MILESTONE_SCHEMA");
    bytes32 public wrongSchemaUID = keccak256("WRONG_SCHEMA");

    function setUp() public {
        vm.startPrank(admin);

        registry = new BrightStartRoleRegistry(admin);
        registry.accreditTeacher(teacher);

        mockEas = new MockEAS();
        verifier = new BrightStartAttestationVerifier(address(mockEas), address(registry), schemaUID);
        vault = new BrightStartVault(address(verifier), paymaster);

        // Fund the vault with 5 ETH
        vm.deal(address(vault), 5 ether);

        vm.stopPrank();
    }

    function test_CreateAndReleaseMilestone() public {
        vm.startPrank(admin);
        vault.createMilestone(1 ether, schemaUID, parentRecipient);
        vm.stopPrank();

        bytes32 attestationUID = keccak256("ATTESTATION_1");
        bytes memory attestationData = abi.encode(
            uint256(101),       // childID
            teacher,            // teacherAddress
            uint16(404),        // barangayID
            uint8(2),           // milestoneType (Phonics Level 1)
            uint8(95),          // score
            bytes32(0),         // locationHash
            uint64(block.timestamp), // timestamp
            bytes("")           // proofMetadata
        );

        mockEas.setAttestation(attestationUID, schemaUID, teacher, uint64(block.timestamp), attestationData);

        uint256 initialBalance = parentRecipient.balance;

        vault.releaseTranche(1, attestationUID);

        assertEq(parentRecipient.balance, initialBalance + 1 ether);
    }

    function test_RevertWhen_UnaccreditedAttester() public {
        vm.startPrank(admin);
        vault.createMilestone(1 ether, schemaUID, parentRecipient);
        vm.stopPrank();

        bytes32 attestationUID = keccak256("ATTESTATION_UNACCREDITED");
        bytes memory attestationData = abi.encode(
            uint256(102),
            unaccreditedUser,
            uint16(404),
            uint8(2),
            uint8(90),
            bytes32(0),
            uint64(block.timestamp),
            bytes("")
        );

        mockEas.setAttestation(attestationUID, schemaUID, unaccreditedUser, uint64(block.timestamp), attestationData);

        vm.expectRevert("Attester lacks educator credentials");
        vault.releaseTranche(1, attestationUID);
    }

    function test_RevertWhen_DoubleRelease() public {
        vm.startPrank(admin);
        vault.createMilestone(1 ether, schemaUID, parentRecipient);
        vm.stopPrank();

        bytes32 attestationUID = keccak256("ATTESTATION_DOUBLE");
        bytes memory attestationData = abi.encode(
            uint256(103),
            teacher,
            uint16(404),
            uint8(2),
            uint8(95),
            bytes32(0),
            uint64(block.timestamp),
            bytes("")
        );

        mockEas.setAttestation(attestationUID, schemaUID, teacher, uint64(block.timestamp), attestationData);

        vault.releaseTranche(1, attestationUID);

        vm.expectRevert("Tranche already released");
        vault.releaseTranche(1, attestationUID);
    }

    function test_RevertWhen_AttestationExpired() public {
        vm.startPrank(admin);
        vault.createMilestone(1 ether, schemaUID, parentRecipient);
        vm.stopPrank();

        bytes32 attestationUID = keccak256("ATTESTATION_EXPIRED");
        uint64 issuedTimestamp = uint64(block.timestamp);

        bytes memory attestationData = abi.encode(
            uint256(104),
            teacher,
            uint16(404),
            uint8(2),
            uint8(95),
            bytes32(0),
            issuedTimestamp,
            bytes("")
        );

        mockEas.setAttestation(attestationUID, schemaUID, teacher, issuedTimestamp, attestationData);

        // Fast-forward EVM time by 2 days so attestation is expired upon verification
        vm.warp(block.timestamp + 2 days);

        vm.expectRevert("Attestation expired");
        vault.releaseTranche(1, attestationUID);
    }

    function test_RevertWhen_SchemaMismatch() public {
        vm.startPrank(admin);
        vault.createMilestone(1 ether, schemaUID, parentRecipient);
        vm.stopPrank();

        bytes32 attestationUID = keccak256("ATTESTATION_WRONG_SCHEMA");
        bytes memory attestationData = abi.encode(
            uint256(105),
            teacher,
            uint16(404),
            uint8(2),
            uint8(95),
            bytes32(0),
            uint64(block.timestamp),
            bytes("")
        );

        mockEas.setAttestation(attestationUID, wrongSchemaUID, teacher, uint64(block.timestamp), attestationData);

        vm.expectRevert("Schema mismatch");
        vault.releaseTranche(1, attestationUID);
    }
}
