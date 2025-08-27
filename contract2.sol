// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/access/Ownable.sol"; 

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/utils/Counters.sol";


contract SubscriptionContract is Ownable, ReentrancyGuard { 
    using Counters for Counters.Counter;

    mapping(address => uint256) public credits;

    uint256 public constant CREDIT_PER_ETH = 10000;
    uint256 public constant DEDUCT_AMOUNT = 5;
 
    event Deposit(address indexed user, uint256 amountEth, uint256 creditsReceived);
    event CreditsDeducted(address indexed user, uint256 amount);
    event Withdrawal(address indexed owner, uint256 amount);
    event NFTCreated(address indexed creator, address nftAddress, string name, string symbol, string uri, uint256 mintAmount);


    modifier hasEnoughCredits(address user, uint256 amount) {
        require(credits[user] >= amount, "Insufficient credits");
        _;
    }

    constructor() Ownable(msg.sender) {}

    function deposit() external payable nonReentrant {
        require(msg.value > 0, "Deposit must be greater than 0");
        
        uint256 creditsToAdd = (msg.value * CREDIT_PER_ETH) / 1 ether;
        credits[msg.sender] += creditsToAdd;
    
        emit Deposit(msg.sender, msg.value, creditsToAdd);
    }


    function deductCredits() external nonReentrant hasEnoughCredits(msg.sender, DEDUCT_AMOUNT) {
        credits[msg.sender] -= DEDUCT_AMOUNT;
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



    // nft

    Counters.Counter private _tokenIds;
    mapping(uint256 => address) public nftCreators;
    uint256 public constant NFT_CREATION_COST = 500;
    address[] public deployedNFTs;
    mapping(address => address[]) public usersNFTs;


    function createNFT(
        string memory name, 
        string memory symbol, 
        string memory uri,
        uint256 mintAmount
    ) external nonReentrant hasEnoughCredits(msg.sender, 500) {
        require(mintAmount > 0, "MUST_BE_>_0");
        credits[msg.sender]-= NFT_CREATION_COST;
        emit CreditsDeducted(msg.sender, 500);

        ERC721URIStorage newNFT = new ERC721URIStorageNFT(name, symbol, msg.sender, uri, mintAmount);
        deployedNFTs.push(address(newNFT));
        usersNFTs[msg.sender].push(address(newNFT));
        
        emit NFTCreated(msg.sender, address(newNFT), name, symbol, uri, mintAmount);

    } 
    
}
contract ERC721URIStorageNFT is ERC721URIStorage, Ownable {
    uint256 private _tokenIds;

    constructor(
        string memory name,
        string memory symbol,
        address creator,
        string memory uri,
        uint256 mintAmount
    ) ERC721(name, symbol) Ownable(creator) {
        for (uint256 i = 0; i < mintAmount; i++) {
            _tokenIds++;
            _safeMint(creator, _tokenIds);
            _setTokenURI(_tokenIds, uri);
        }
    }
}