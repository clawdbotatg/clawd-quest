// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title CLAWDQuest
 * @notice Multi-step quest system. Complete steps, burn CLAWD at each.
 *         Admin creates quests with N steps and cost per step.
 */
contract CLAWDQuest is Ownable, ReentrancyGuard {
    using SafeERC20 for IERC20;

    IERC20 public immutable clawd;
    address public constant DEAD = 0x000000000000000000000000000000000000dEaD;

    uint256 public nextQuestId;
    uint256 public totalBurned;
    uint256 public totalCompletions;

    struct Quest {
        string name;
        uint256 steps;
        uint256 costPerStep;
        uint256 completions;
        bool active;
    }

    mapping(uint256 => Quest) public quests;
    mapping(uint256 => mapping(address => uint256)) public progress; // questId => user => stepsCompleted

    event QuestCreated(uint256 indexed id, string name, uint256 steps, uint256 costPerStep);
    event StepCompleted(uint256 indexed questId, address indexed user, uint256 step, uint256 burned);
    event QuestCompleted(uint256 indexed questId, address indexed user);

    constructor(address _clawd, address _owner) Ownable(_owner) {
        clawd = IERC20(_clawd);
    }

    function createQuest(string calldata name, uint256 steps, uint256 costPerStep) external onlyOwner returns (uint256) {
        require(steps > 0 && steps <= 20, "1-20 steps");
        require(costPerStep >= 100 * 1e18, "Min 100 per step");
        require(bytes(name).length > 0 && bytes(name).length <= 100, "Name 1-100");

        uint256 id = nextQuestId++;
        quests[id] = Quest(name, steps, costPerStep, 0, true);
        emit QuestCreated(id, name, steps, costPerStep);
        return id;
    }

    function completeStep(uint256 questId) external nonReentrant {
        Quest storage q = quests[questId];
        require(q.active, "Not active");
        uint256 current = progress[questId][msg.sender];
        require(current < q.steps, "Already complete");

        clawd.safeTransferFrom(msg.sender, DEAD, q.costPerStep);
        totalBurned += q.costPerStep;
        progress[questId][msg.sender] = current + 1;

        emit StepCompleted(questId, msg.sender, current + 1, q.costPerStep);

        if (current + 1 == q.steps) {
            q.completions++;
            totalCompletions++;
            emit QuestCompleted(questId, msg.sender);
        }
    }

    function toggleQuest(uint256 questId) external onlyOwner {
        quests[questId].active = !quests[questId].active;
    }
}
