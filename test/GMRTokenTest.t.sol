// SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {DeployGMRToken} from "script/DeployGMRToken.s.sol";
import {GMRToken} from "src/GMRToken.sol";

contract GMRTokenTest is Test {
    GMRToken public gmrToken;
    DeployGMRToken public deployer;

    uint256 public constant STARTING_BALANCE = 100 ether;
    uint256 public constant INITIAL_SUPPLY = 1000 ether;

    address bob = makeAddr("bob");
    address alice = makeAddr("alice");
    address deployerAddress = address(1);

    function setUp() public {
        deployer = new DeployGMRToken();
        gmrToken = deployer.run();

        // The deployer (msg.sender) gets INITIAL_SUPPLY
        // Transfer STARTING_BALANCE to bob for tests
        vm.prank(msg.sender);
        gmrToken.transfer(bob, STARTING_BALANCE);
    }

    function testStartingBalance() public {
        assertEq(STARTING_BALANCE, gmrToken.balanceOf(bob));
        // Ensure deployer's balance is correct
        assertEq(gmrToken.balanceOf(msg.sender), INITIAL_SUPPLY - STARTING_BALANCE);
    }

    function testAllowancesWork() public {
        uint256 initialAllowance = 1000;

        // Bob approves alice to spend on his behalf
        vm.prank(bob);
        gmrToken.approve(alice, initialAllowance);

        // Check allowance set correctly
        assertEq(gmrToken.allowance(bob, alice), initialAllowance);

        uint256 transferAmount = 500;

        vm.prank(alice);
        gmrToken.transferFrom(bob, alice, transferAmount);

        assertEq(gmrToken.balanceOf(alice), transferAmount);
        assertEq(gmrToken.balanceOf(bob), STARTING_BALANCE - transferAmount);
        // Allowance should be decreased
        assertEq(gmrToken.allowance(bob, alice), initialAllowance - transferAmount);
    }

    function testAllowanceRevertsWhenInsufficient() public {
        uint256 initialAllowance = 200;
        vm.prank(bob);
        gmrToken.approve(alice, initialAllowance);

        uint256 transferAmount = 300; // More than allowance

        vm.prank(alice);
        vm.expectRevert();
        gmrToken.transferFrom(bob, alice, transferAmount);

        // Balances unchanged
        assertEq(gmrToken.balanceOf(bob), STARTING_BALANCE);
        assertEq(gmrToken.balanceOf(alice), 0);
        // Allowance unchanged
        assertEq(gmrToken.allowance(bob, alice), initialAllowance);
    }

    function testTransfer() public {
        uint256 transferAmount = 50 ether;
        uint256 bobStarting = gmrToken.balanceOf(bob);
        uint256 aliceStarting = gmrToken.balanceOf(alice);

        vm.prank(bob);
        bool success = gmrToken.transfer(alice, transferAmount);
        assertTrue(success);

        assertEq(gmrToken.balanceOf(bob), bobStarting - transferAmount);
        assertEq(gmrToken.balanceOf(alice), aliceStarting + transferAmount);
    }

    function testTransferRevertsWhenInsufficientBalance() public {
        uint256 bobBalance = gmrToken.balanceOf(bob);
        uint256 transferAmount = bobBalance + 1 ether;

        vm.prank(bob);
        vm.expectRevert();
        gmrToken.transfer(alice, transferAmount);

        // Balances unchanged
        assertEq(gmrToken.balanceOf(bob), bobBalance);
        assertEq(gmrToken.balanceOf(alice), 0);
    }

    function testTransferToZeroAddressReverts() public {
        vm.prank(bob);
        vm.expectRevert();
        gmrToken.transfer(address(0), 10 ether);
    }

    function testApproveCanUpdateAllowance() public {
        uint256 firstAllowance = 1000;
        vm.prank(bob);
        gmrToken.approve(alice, firstAllowance);
        assertEq(gmrToken.allowance(bob, alice), firstAllowance);

        uint256 secondAllowance = 2000;
        vm.prank(bob);
        gmrToken.approve(alice, secondAllowance);
        assertEq(gmrToken.allowance(bob, alice), secondAllowance);
    }

    function testTransferFromFullAllowance() public {
        uint256 allowance = STARTING_BALANCE;
        vm.prank(bob);
        gmrToken.approve(alice, allowance);

        vm.prank(alice);
        gmrToken.transferFrom(bob, alice, STARTING_BALANCE);

        assertEq(gmrToken.balanceOf(alice), STARTING_BALANCE);
        assertEq(gmrToken.balanceOf(bob), 0);
        assertEq(gmrToken.allowance(bob, alice), 0);
    }

    function testMetadata() public {
        assertEq(gmrToken.name(), "GMRToken");
        assertEq(gmrToken.symbol(), "GMR");
        assertEq(gmrToken.decimals(), 18);
    }

    function testTotalSupply() public {
        assertEq(gmrToken.totalSupply(), INITIAL_SUPPLY);
    }
}
