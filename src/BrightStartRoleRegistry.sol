// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/AccessControl.sol";

/**
 * @title BrightStartRoleRegistry
 * @notice Manages accredited identities for Barangay Child Development Workers,
 * K-3 elementary teachers, LGU auditors, and system administrators on Base.
 */
contract BrightStartRoleRegistry is AccessControl {
    bytes32 public constant ACCREDITED_TEACHER_ROLE = keccak256("ACCREDITED_TEACHER_ROLE");
    bytes32 public constant BARANGAY_WORKER_ROLE = keccak256("BARANGAY_WORKER_ROLE");
    bytes32 public constant LGU_AUDITOR_ROLE = keccak256("LGU_AUDITOR_ROLE");

    event EducatorAccredited(address indexed educator, bytes32 indexed role);
    event EducatorRevoked(address indexed educator, bytes32 indexed role);

    constructor(address defaultAdmin) {
        _grantRole(DEFAULT_ADMIN_ROLE, defaultAdmin);
    }

    function accreditTeacher(address teacher) external onlyRole(DEFAULT_ADMIN_ROLE) {
        _grantRole(ACCREDITED_TEACHER_ROLE, teacher);
        emit EducatorAccredited(teacher, ACCREDITED_TEACHER_ROLE);
    }

    function accreditBarangayWorker(address worker) external onlyRole(DEFAULT_ADMIN_ROLE) {
        _grantRole(BARANGAY_WORKER_ROLE, worker);
        emit EducatorAccredited(worker, BARANGAY_WORKER_ROLE);
    }

    function revokeAccreditation(address educator, bytes32 role) external onlyRole(DEFAULT_ADMIN_ROLE) {
        _revokeRole(role, educator);
        emit EducatorRevoked(educator, role);
    }
}
