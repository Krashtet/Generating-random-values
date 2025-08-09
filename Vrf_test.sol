// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {VRFConsumerBaseV2Plus} from "@chainlink/contracts@1.4.0/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import {VRFV2PlusClient} from "@chainlink/contracts@1.4.0/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";

/**
 * @title VRFTest
 * @dev Простой тестовый контракт для проверки работы VRF Coordinator
 */
contract VRFTest is VRFConsumerBaseV2Plus {
    
    // Sepolia VRF Coordinator
    address public vrfCoordinator = 0x9DdfaCa8183c41ad55329BdeeD9F6A8d53168B1B;
    
    // Gas lane key hash
    bytes32 public s_keyHash = 0x787d74caea10b2b357790d5b5247c2f63d1d91572a9846f780606e4d953677ae;
    
    // Subscription ID
    uint256 public s_subscriptionId;
    
    // Request settings
    uint32 public callbackGasLimit = 40000;
    uint16 public requestConfirmations = 3;
    uint32 public numWords = 1;
    
    // Test results
    mapping(uint256 => uint256) public randomResults;
    mapping(uint256 => bool) public requestCompleted;
    
    event RandomRequested(uint256 requestId, address requester);
    event RandomReceived(uint256 requestId, uint256 randomNumber);
    
    constructor(uint256 subscriptionId) VRFConsumerBaseV2Plus(vrfCoordinator) {
        s_subscriptionId = subscriptionId;
    }
    
    /**
     * @dev Запрашивает случайное число
     */
    function requestRandomNumber() external returns (uint256) {
        uint256 requestId = s_vrfCoordinator.requestRandomWords(
            VRFV2PlusClient.RandomWordsRequest({
                keyHash: s_keyHash,
                subId: s_subscriptionId,
                requestConfirmations: requestConfirmations,
                callbackGasLimit: callbackGasLimit,
                numWords: numWords,
                extraArgs: VRFV2PlusClient._argsToBytes(
                    VRFV2PlusClient.ExtraArgsV1({nativePayment: false})
                )
            })
        );
        
        emit RandomRequested(requestId, msg.sender);
        return requestId;
    }
    
    /**
     * @dev Callback функция от VRF Coordinator
     */
    function fulfillRandomWords(uint256 requestId, uint256[] calldata randomWords) internal override {
        require(!requestCompleted[requestId], "Request already fulfilled");
        
        randomResults[requestId] = randomWords[0];
        requestCompleted[requestId] = true;
        
        emit RandomReceived(requestId, randomWords[0]);
    }
    
    /**
     * @dev Проверяет статус запроса
     */
    function getRequestStatus(uint256 requestId) external view returns (bool completed, uint256 result) {
        return (requestCompleted[requestId], randomResults[requestId]);
    }
    
    /**
     * @dev Обновляет subscription ID
     */
    function updateSubscriptionId(uint256 newSubscriptionId) external {
        s_subscriptionId = newSubscriptionId;
    }
    
    /**
     * @dev Обновляет gas limit
     */
    function updateCallbackGasLimit(uint32 newGasLimit) external {
        callbackGasLimit = newGasLimit;
    }
} 