// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployOurToken} from "../script/DeployOurToken.s.sol";
import {OurToken} from "../src/OurToken.sol";
import {Test, console} from "forge-std/Test.sol";
import {StdCheats} from "forge-std/StdCheats.sol";

interface MintableToken {
    function mint(address, uint256) external;
}

contract OurTokenTest is StdCheats, Test {
    OurToken public ourToken;
    DeployOurToken public deployer;

    address bob = makeAddr("bob");
    address alice = makeAddr("alice");

    uint256 public constant STARTING_BALANCE = 100 ether;

    function setUp() public {
        deployer = new DeployOurToken();
        ourToken = deployer.run();

        // Transfer some tokens to bob for testing
        vm.prank(msg.sender);
        ourToken.transfer(bob, STARTING_BALANCE);
    }

    // ========================
    // Original Tests
    // ========================

    function testInitialSupply() public view {
        assertEq(ourToken.totalSupply(), deployer.INITIAL_SUPPLY());
    }

    function testUsersCantMint() public {
        vm.expectRevert();
        MintableToken(address(ourToken)).mint(address(this), 1);
    }

    // ========================
    // Transfer Tests
    // ========================

    function testBobBalance() public view {
        assertEq(ourToken.balanceOf(bob), STARTING_BALANCE);
    }

    function testTransferSuccess() public {
        uint256 transferAmount = 10 ether;
        uint256 bobBalanceBefore = ourToken.balanceOf(bob);

        vm.prank(bob);
        ourToken.transfer(alice, transferAmount);

        assertEq(ourToken.balanceOf(alice), transferAmount);
        assertEq(ourToken.balanceOf(bob), bobBalanceBefore - transferAmount);
    }

    function testTransferFailsIfInsufficientBalance() public {
        // Bob tries to send more than he has
        vm.prank(bob);
        vm.expectRevert();
        ourToken.transfer(alice, STARTING_BALANCE + 1 ether);
    }

    function testTransferToZeroAddressFails() public {
        vm.prank(bob);
        vm.expectRevert();
        ourToken.transfer(address(0), 1 ether);
    }

    function testTransferZeroAmount() public {
        uint256 bobBalanceBefore = ourToken.balanceOf(bob);

        vm.prank(bob);
        ourToken.transfer(alice, 0);

        // Balance should remain unchanged
        assertEq(ourToken.balanceOf(bob), bobBalanceBefore);
        assertEq(ourToken.balanceOf(alice), 0);
    }

    // ========================
    // Allowance Tests
    // ========================

    function testApprove() public {
        uint256 allowanceAmount = 50 ether;

        vm.prank(bob);
        ourToken.approve(alice, allowanceAmount);

        assertEq(ourToken.allowance(bob, alice), allowanceAmount);
    }

    function testTransferFrom() public {
        uint256 allowanceAmount = 50 ether;
        uint256 transferAmount = 30 ether;

        // Bob approves alice to spend on his behalf
        vm.prank(bob);
        ourToken.approve(alice, allowanceAmount);

        // Alice spends bob's tokens
        vm.prank(alice);
        ourToken.transferFrom(bob, alice, transferAmount);

        assertEq(ourToken.balanceOf(alice), transferAmount);
        assertEq(ourToken.balanceOf(bob), STARTING_BALANCE - transferAmount);
        // Allowance should be reduced
        assertEq(ourToken.allowance(bob, alice), allowanceAmount - transferAmount);
    }

    function testTransferFromFailsWithoutApproval() public {
        // Alice tries to spend bob's tokens without approval
        vm.prank(alice);
        vm.expectRevert();
        ourToken.transferFrom(bob, alice, 10 ether);
    }

    function testTransferFromFailsIfExceedsAllowance() public {
        uint256 allowanceAmount = 10 ether;

        vm.prank(bob);
        ourToken.approve(alice, allowanceAmount);

        // Alice tries to spend more than approved
        vm.prank(alice);
        vm.expectRevert();
        ourToken.transferFrom(bob, alice, allowanceAmount + 1 ether);
    }

    function testAllowanceResetsAfterFullSpend() public {
        uint256 allowanceAmount = 50 ether;

        vm.prank(bob);
        ourToken.approve(alice, allowanceAmount);

        vm.prank(alice);
        ourToken.transferFrom(bob, alice, allowanceAmount);

        // Allowance should now be zero
        assertEq(ourToken.allowance(bob, alice), 0);
    }

    function testApproveOverwritesPreviousAllowance() public {
        vm.prank(bob);
        ourToken.approve(alice, 50 ether);

        // Bob changes the allowance
        vm.prank(bob);
        ourToken.approve(alice, 20 ether);

        assertEq(ourToken.allowance(bob, alice), 20 ether);
    }

    // ========================
    // Token Metadata Tests
    // ========================

    function testTokenName() public view {
        assertEq(ourToken.name(), "OurToken");
    }

    function testTokenSymbol() public view {
        assertEq(ourToken.symbol(), "OT");
    }

    function testTokenDecimals() public view {
        assertEq(ourToken.decimals(), 18);
    }

    // ========================
    // High Value Transfer Test
    // ========================

    function testHighValueTransfer() public {
        uint256 largeAmount = STARTING_BALANCE;

        vm.prank(bob);
        ourToken.transfer(alice, largeAmount);

        assertEq(ourToken.balanceOf(alice), largeAmount);
        assertEq(ourToken.balanceOf(bob), 0);
    }
}
