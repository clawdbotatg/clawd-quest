// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "forge-std/Test.sol";
import "../contracts/CLAWDQuest.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockCLAWD is ERC20 {
    constructor() ERC20("CLAWD","CLAWD") { _mint(msg.sender, 100e27); }
}

contract CLAWDQuestTest is Test {
    CLAWDQuest public quest;
    MockCLAWD public clawd;
    address owner = address(0xBEEF);
    address alice = address(0xA11CE);
    address constant DEAD = 0x000000000000000000000000000000000000dEaD;
    uint256 constant COST = 1000 * 1e18;

    function setUp() public {
        clawd = new MockCLAWD();
        quest = new CLAWDQuest(address(clawd), owner);
        clawd.transfer(alice, 10e24);
        vm.prank(alice); clawd.approve(address(quest), type(uint256).max);
    }

    function test_CreateQuest() public {
        vm.prank(owner);
        uint256 id = quest.createQuest("First Quest", 3, COST);
        assertEq(id, 0);
        (string memory name, uint256 steps, uint256 cost,,) = quest.quests(0);
        assertEq(name, "First Quest"); assertEq(steps, 3); assertEq(cost, COST);
    }

    function test_CompleteStep() public {
        vm.prank(owner); quest.createQuest("Q", 3, COST);
        uint256 deadBefore = clawd.balanceOf(DEAD);
        vm.prank(alice); quest.completeStep(0);
        assertEq(quest.progress(0, alice), 1);
        assertEq(clawd.balanceOf(DEAD), deadBefore + COST);
    }

    function test_FullQuestCompletion() public {
        vm.prank(owner); quest.createQuest("Q", 2, COST);
        vm.prank(alice); quest.completeStep(0);
        vm.prank(alice); quest.completeStep(0);
        assertEq(quest.totalCompletions(), 1);
    }

    function test_RevertExtraStep() public {
        vm.prank(owner); quest.createQuest("Q", 1, COST);
        vm.prank(alice); quest.completeStep(0);
        vm.prank(alice);
        vm.expectRevert(bytes("Already complete"));
        quest.completeStep(0);
    }

    function test_Toggle() public {
        vm.prank(owner); quest.createQuest("Q", 1, COST);
        vm.prank(owner); quest.toggleQuest(0);
        vm.prank(alice);
        vm.expectRevert(bytes("Not active"));
        quest.completeStep(0);
    }

    function test_Stats() public {
        vm.prank(owner); quest.createQuest("Q", 1, COST);
        vm.prank(alice); quest.completeStep(0);
        assertEq(quest.totalBurned(), COST);
    }
}
