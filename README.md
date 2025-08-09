# Casino Smart Contract

## Описание
Casino - это смарт-контракт для игры в казино на блокчейне Ethereum, использующий Chainlink VRF для генерации случайных чисел. Игроки могут делать ставки токенами и выигрывать с вероятностью 50%.

## Функциональность

### Основные функции
- **flip(uint256 amount)** - основная функция для ставки
- **withdrawFunds(uint256 amount)** - вывод средств владельцем
- **updateBetLimits(uint256 _minBet, uint256 _maxBet)** - обновление лимитов ставок
- **fundContract(uint256 amount)** - пополнение баланса контракта

### Параметры игры
- Минимальная ставка: 10 токенов
- Максимальная ставка: 100 токенов
- Комиссия: 2%
- Множитель выигрыша: 2x

## Технические детали

### Сеть
- **Сеть**: Sepolia Testnet
- **VRF Coordinator**: 0x9DdfaCa8183c41ad55329BdeeD9F6A8d53168B1B
- **Токен**: 0x8af0c99f72DD0D2929B00B755f3E6AdeC82f0267

### Зависимости
```solidity
import {VRFConsumerBaseV2Plus} from "@chainlink/contracts@1.4.0/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import {VRFV2PlusClient} from "@chainlink/contracts@1.4.0/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
```

## Развертывание

### Требования
1. Подписка на Chainlink VRF
2. LINK токены для оплаты VRF запросов
3. Токены для ставок

### Шаги развертывания
1. Получите subscription ID от Chainlink
2. Разверните контракт с subscription ID в конструкторе
3. Пополните контракт токенами для выплат
4. Настройте лимиты ставок

## Использование

### Для игроков
1. Одобрите токены контракту (approve)
2. Вызовите функцию `flip(amount)`
3. Дождитесь выполнения VRF запроса
4. Проверьте результат через событие `GameFinished`

### Для владельца
- `withdrawFunds()` - вывод средств
- `updateBetLimits()` - изменение лимитов
- `contractBalance()` - проверка баланса

## События
- `GameStarted` - игра началась
- `GameFinished` - игра завершена
- `FundsWithdrawn` - средства выведены
- `BetLimitsUpdated` - лимиты обновлены

## Безопасность
⚠️ **ВАЖНО**: Это тестовый контракт. Не используйте в продакшене без аудита.

## Лицензия
MIT 