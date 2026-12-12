// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

struct Attestation {
    bytes32 uid;
    bytes32 schema;
    uint64 time;
    uint64 expirationTime;
    uint64 revocationTime;
    bytes32 refUID;
    address recipient;
    address attester;
    bool revocable;
    bytes data;
}

interface IEAS {
    function getAttestation(bytes32 uid) external view returns (Attestation memory);
    function isAttestationValid(bytes32 uid) external view returns (bool);
}

interface IRoleRegistry {
    function hasRole(bytes32 role, address account) external view returns (bool);
}

/**
 * @title BrightStartAttestationVerifier
 * @notice Validates EAS attestations signed by accredited educators before funding release.
 */
contract BrightStartAttestationVerifier {
    IEAS public immutable eas;
    IRoleRegistry public immutable roleRegistry;
    bytes32 public immutable milestoneSchemaUID;

    bytes32 public constant ACCREDITED_TEACHER_ROLE = keccak256("ACCREDITED_TEACHER_ROLE");
    bytes32 public constant BARANGAY_WORKER_ROLE = keccak256("BARANGAY_WORKER_ROLE");

    event MilestoneVerified(bytes32 indexed attestationUID, uint256 indexed childID, uint8 milestoneType);

    constructor(address _eas, address _roleRegistry, bytes32 _schemaUID) {
        require(_eas != address(0), "Zero address EAS");
        require(_roleRegistry != address(0), "Zero address RoleRegistry");
        eas = IEAS(_eas);
        roleRegistry = IRoleRegistry(_roleRegistry);
        milestoneSchemaUID = _schemaUID;
    }

    function verifyAttestation(bytes32 _attestationUID) external returns (bool) {
        require(eas.isAttestationValid(_attestationUID), "Attestation invalid or revoked");

        Attestation memory att = eas.getAttestation(_attestationUID);
        require(att.schema == milestoneSchemaUID, "Schema mismatch");

        bool isTeacher = roleRegistry.hasRole(ACCREDITED_TEACHER_ROLE, att.attester);
        bool isWorker = roleRegistry.hasRole(BARANGAY_WORKER_ROLE, att.attester);
        require(isTeacher || isWorker, "Attester lacks educator credentials");

        (
            uint256 childID,
            address teacherAddress,
            , // barangayID unused in validation
            uint8 milestoneType,
            , // scoreOrLevel unused in validation
            , // locationHash unused in validation
            uint64 timestamp,
             // proofMetadata unused in validation
        ) = abi.decode(att.data, (uint256, address, uint16, uint8, uint8, bytes32, uint64, bytes));

        require(teacherAddress == att.attester, "Teacher address mismatch");
        require(block.timestamp <= timestamp + 1 days, "Attestation expired");

        emit MilestoneVerified(_attestationUID, childID, milestoneType);
        return true;
    }
}
