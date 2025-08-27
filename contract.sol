// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/access/Ownable.sol"; 

contract SubscriptionContract is Ownable, ReentrancyGuard { 

    mapping(address => uint256) public credits;

    uint256 public constant CREDIT_PER_ETH = 10000;
    uint256 public constant DEDUCT_AMOUNT = 5;
 
    event Deposit(address indexed user, uint256 amountEth, uint256 creditsReceived);
    event CreditsDeducted(address indexed user, uint256 amount);
    event Withdrawal(address indexed owner, uint256 amount);


    modifier hasEnoughCredits(address user) {
        require(credits[user] >= 5, "Insufficient credits");
        _;
    }

    constructor() ownable() {}

    function deposit() external payable nonReentrant {
        require(msg.value > 0, "Deposit must be greater than 0");
        
        uint256 creditsToAdd = (msg.value * CREDIT_PER_ETH) / 1 ether;
        credits[msg.sender] += creditsToAdd;
    
        emit Deposit(msg.sender, msg.value, creditsToAdd);
    }


    function deductCredits() external nonReentrant hasEnoughCredits(msg.sender) {
        credits[msg.sender] -= amount;
    }

    function getCredits(address user) external view returns (uint256) {
        return credits[user];
    }


    function withdraw(uint256 amount) external onlyOwner nonReentrant {
        require(amount <= address(this).balance, "Insufficient contract balance");
        (bool success, ) = payable(owner()).call{value: amount}("");
        require(success, "ETH_TRANSFER_FAILED");
        
        emit Withdrawal(owner(), amount);
    } 
    
    function setCredits(address user, uint256 amount) external onlyOwner{
        credits[user] = amount;
    }

    
}