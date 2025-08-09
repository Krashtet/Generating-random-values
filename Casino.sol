// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {VRFConsumerBaseV2Plus} from "@chainlink/contracts@1.4.0/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import {VRFV2PlusClient} from "@chainlink/contracts@1.4.0/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/**
 * @notice A Chainlink VRF consumer which uses randomness to mimic the rolling
 * of a 20 sided dice
 */

/**
 * Request testnet LINK and ETH here: https://faucets.chain.link/
 * Find information on LINK Token Contracts and get the latest ETH and LINK faucets here: https://docs.chain.link/docs/link-token-contracts/
 */

/**
 * THIS IS AN EXAMPLE CONTRACT THAT USES HARDCODED VALUES FOR CLARITY.
 * THIS IS AN EXAMPLE CONTRACT THAT USES UN-AUDITED CODE.
 * DO NOT USE THIS CODE IN PRODUCTION.
 */

contract Casino is VRFConsumerBaseV2Plus {
    uint256 private constant ROLL_IN_PROGRESS = 42;

    // Your subscription ID.
    uint256 public s_subscriptionId;
    
    // Owner address
    address public owner;

    // Sepolia coordinator. For other networks,
    // see https://docs.chain.link/vrf/v2-5/supported-networks#configurations
    address public vrfCoordinator = 0x9DdfaCa8183c41ad55329BdeeD9F6A8d53168B1B;

    // The gas lane to use, which specifies the maximum gas price to bump to.
    // For a list of available gas lanes on each network,
    // see https://docs.chain.link/vrf/v2-5/supported-networks#configurations
    bytes32 public s_keyHash =
        0x787d74caea10b2b357790d5b5247c2f63d1d91572a9846f780606e4d953677ae;

    // Depends on the number of requested values that you want sent to the
    // fulfillRandomWords() function. Storing each word costs about 20,000 gas,
    // so 40,000 is a safe default for this example contract. Test and adjust
    // this limit based on the network that you select, the size of the request,
    // and the processing of the callback request in the fulfillRandomWords()
    // function.
    uint32 public callbackGasLimit = 40000;

    // The default is 3, but you can set this higher.
    uint16 public requestConfirmations = 3;

    // For this example, retrieve 1 random value in one request.
    // Cannot exceed VRFCoordinatorV2_5.MAX_NUM_WORDS.
    uint32 public numWords = 1;

    // Token for betting
    IERC20 public immutable token = IERC20(0x8af0c99f72DD0D2929B00B755f3E6AdeC82f0267);

    // Betting settings
    uint256 public MIN_BET_AMOUNT = 10 ether;
    uint256 public MAX_BET_AMOUNT = 100 ether;
    uint256 public constant FEE_PERCENT = 2; // 2% комиссия
    uint256 public constant WIN_MULTIPLIER = 2; // 2x выигрыш

    // Game statuses
    enum GameStatus { PENDING, WIN, LOST }

    // Game structure
    struct Game {
        address player;
        uint256 amount;
        GameStatus status;
        bool exists;
    }

    // Mapping queries to games
    mapping(uint256 => Game) public games;

    event GameStarted(uint256 requestId, address player, uint256 amount);
    event GameFinished(uint256 requestId, address player, uint256 amount, GameStatus status);
    event FundsWithdrawn(address recipient, uint256 amount);
    event BetLimitsUpdated(uint256 minBet, uint256 maxBet);
    event Received(address sender, uint amount);

    /**
     * @notice Constructor inherits VRFConsumerBaseV2Plus
     *
     * @dev NETWORK: Sepolia
     *
     * @param subscriptionId subscription ID that this consumer contract can use
     */
    constructor(uint256 subscriptionId) VRFConsumerBaseV2Plus(vrfCoordinator) {
        s_subscriptionId = subscriptionId;
        owner = msg.sender;
    }
    
    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner can call this function");
        _;
    }

    // Function for betting
    function flip(uint256 amount) external {
        require(amount >= MIN_BET_AMOUNT, "Minimum bet is 10 tokens");
        require(amount <= MAX_BET_AMOUNT, "Maximum bet is 100 tokens");
        require(amount > 0, "Amount must be greater than 0");
        // Checking the possibility of payment upon winning
        require(token.balanceOf(address(this)) >= amount * 2, "Contract has insufficient funds");
        
        // We transfer tokens from the player
        require(token.transferFrom(msg.sender, address(this), amount), "Transfer failed");

        // Request a random number
        uint256 requestId = s_vrfCoordinator.requestRandomWords(
            VRFV2PlusClient.RandomWordsRequest({
                keyHash: s_keyHash,
                subId: s_subscriptionId,
                requestConfirmations: requestConfirmations,
                callbackGasLimit: callbackGasLimit,
                numWords: numWords,
                extraArgs: VRFV2PlusClient._argsToBytes(
                    // Set nativePayment to true to pay for VRF requests with Sepolia ETH instead of LINK
                    VRFV2PlusClient.ExtraArgsV1({nativePayment: false})
                )
            })
        );

        // Creating a game
        games[requestId] = Game({
            player: msg.sender,
            amount: amount,
            status: GameStatus.PENDING,
            exists: true
        });

        emit GameStarted(requestId, msg.sender, amount);
    }

    /**
     * @notice Callback function used by VRF Coordinator to return the random number to this contract.
     *
     * @dev Some action on the contract state should be taken here, like storing the result.
     * @dev WARNING: take care to avoid having multiple VRF requests in flight if their order of arrival would result
     * in contract states with different outcomes. Otherwise miners or the VRF operator would could take advantage
     * by controlling the order.
     * @dev The VRF Coordinator will only send this function verified responses, and the parent VRFConsumerBaseV2
     * contract ensures that this method only receives randomness from the designated VRFCoordinator.
     *
     * @param requestId uint256
     * @param randomWords  uint256[] The random result returned by the oracle.
     */

    // Callback function from Chainlink VRF
    // Called automatically with requestId in the flip function
    function fulfillRandomWords(uint256 requestId, uint256[] calldata randomWords) internal override {
        require(games[requestId].exists, "Game not found");
        
        Game storage game = games[requestId];

        // We determine the result (50% chance)
        bool isWin = randomWords[0] % 2 == 0;

        if (isWin) {
            // Calculate the winnings (2x minus 2% commission)
            uint256 winAmount = game.amount * 2 * (100 - FEE_PERCENT) / 100;
            require(token.transfer(game.player, winAmount), "Transfer failed");
            // Updating the bet status
            game.status = GameStatus.WIN;
        } else {
            game.status = GameStatus.LOST;
        }

        emit GameFinished(requestId, game.player, game.amount, game.status);
    }

    // Function for withdrawal of funds
    function withdrawFunds(uint256 amount) external onlyOwner {
        require(token.transfer(owner(), amount), "Transfer failed");
        emit FundsWithdrawn(owner(), amount);
    }

    // Function for updating betting limits
    function updateBetLimits(uint256 _minBet, uint256 _maxBet) external onlyOwner {
        MIN_BET_AMOUNT = _minBet;
        MAX_BET_AMOUNT = _maxBet;
        emit BetLimitsUpdated(_minBet, _maxBet);
    }

    // Function for checking the balance of a contract
    function contractBalance() external view onlyOwner returns (uint256) {
        return token.balanceOf(address(this));
    }

    // Function for replenishing the contract balance
    function fundContract(uint256 amount) external {
        require(token.transferFrom(msg.sender, address(this), amount), "Transfer failed");
    }

    // Function to accept ETH with empty calldata (normal transfers)
    receive() external payable {
        emit Received(msg.sender, msg.value);
    }

    // View ETH balance on contract
    function getContractBalance() public view returns (uint256) {
        return address(this).balance;
    }

    // Withdrawal of randomly deposited tokens
    function recoverETH() external onlyOwner {
        uint256 balance = address(this).balance;
        require(balance > 0, "No ETH balance");
        (bool success, ) = owner().call{value: balance}("");
        require(success, "ETH transfer failed");
    }

    function recoverERC20(address tokenAddress, uint256 amount) external onlyOwner {
        IERC20(tokenAddress).transfer(owner(), amount);
    }
}
