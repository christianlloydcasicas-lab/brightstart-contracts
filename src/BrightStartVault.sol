// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

interface IAttestationVerifier {
    function verifyAttestation(bytes32 _attestationUID) external returns (bool);
    function milestoneSchemaUID() external view returns (bytes32);
}

contract BrightStartVault is Ownable, ReentrancyGuard {
    IAttestationVerifier public attestationVerifier;
    address public paymaster;

    struct Milestone {
        uint256 trancheAmount;
        bytes32 requiredSchemaUID;
        bool isReleased;
        address payable recipient;
    }

    mapping(uint256 => Milestone) public milestones;
    mapping(bytes32 => bool) public usedAttestations;
    uint256 public milestoneCount;

    event MilestoneCreated(uint256 indexed id, uint256 amount, address recipient);
    event TrancheReleased(uint256 indexed id, bytes32 indexed attestationUID, address recipient, uint256 amount);
    event PaymasterUpdated(address indexed newPaymaster);

    constructor(address _attestationVerifier, address _paymaster) Ownable(msg.sender) {
        require(_attestationVerifier != address(0), "Zero address verifier");
        require(_paymaster != address(0), "Zero address paymaster");
        attestationVerifier = IAttestationVerifier(_attestationVerifier);
        paymaster = _paymaster;
    }

    function setPaymaster(address _paymaster) external onlyOwner {
        require(_paymaster != address(0), "Zero address paymaster");
        paymaster = _paymaster;
        emit PaymasterUpdated(_paymaster);
    }

    function createMilestone(
        uint256 _amount,
        bytes32 _schemaUID,
        address payable _recipient
    ) external onlyOwner {
        require(_recipient != address(0), "Zero address recipient");
        require(_amount > 0, "Invalid tranche amount");

        milestoneCount++;
        milestones[milestoneCount] = Milestone({
            trancheAmount: _amount,
            requiredSchemaUID: _schemaUID,
            isReleased: false,
            recipient: _recipient
        });

        emit MilestoneCreated(milestoneCount, _amount, _recipient);
    }

    function releaseTranche(uint256 _milestoneId, bytes32 _attestationUID) external nonReentrant {
        Milestone storage m = milestones[_milestoneId];
        require(m.recipient != address(0), "Milestone does not exist");
        require(!m.isReleased, "Tranche already released");
        require(!usedAttestations[_attestationUID], "Attestation already used");
        require(address(this).balance >= m.trancheAmount, "Insufficient vault balance");

        if (m.requiredSchemaUID != bytes32(0)) {
            require(
                attestationVerifier.milestoneSchemaUID() == m.requiredSchemaUID,
                "Milestone schema mismatch"
            );
        }

        bool isValid = attestationVerifier.verifyAttestation(_attestationUID);
        require(isValid, "Attestation verification failed");

        m.isReleased = true;
        usedAttestations[_attestationUID] = true;

        emit TrancheReleased(_milestoneId, _attestationUID, m.recipient, m.trancheAmount);

        (bool success, ) = m.recipient.call{value: m.trancheAmount}("");
        require(success, "Payout transfer failed");
    }

    receive() external payable {}
}
