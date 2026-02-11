// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import { UniversalRouter } from "@uniswap/universal-router/contracts/UniversalRouter.sol";
import { Commands } from "@uniswap/universal-router/contracts/libraries/Commands.sol";
import { IPoolManager } from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import { IV4Router } from "@uniswap/v4-periphery/src/interfaces/IV4Router.sol";
import { Actions } from "@uniswap/v4-periphery/src/libraries/Actions.sol";
import { IPermit2 } from "@uniswap/permit2/src/interfaces/IPermit2.sol";
import { IERC20 } from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import { StateLibrary } from "@uniswap/v4-core/src/libraries/StateLibrary.sol";
import {Currency, CurrencyLibrary} from "@uniswap/v4-core/src/types/Currency.sol";
import { IHooks } from "@uniswap/v4-core/src/interfaces/IHooks.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import { IExerciceSolution } from "../interfaces/IExerciceSolution.sol";
import {IPositionManager} from "@uniswap/v4-periphery/src/interfaces/IPositionManager.sol";

contract Swapper is IExerciceSolution {
    using StateLibrary for IPoolManager;

    UniversalRouter public immutable router;
    IPoolManager public immutable poolManager;
    IPermit2 public immutable permit2;
    IPositionManager public immutable positionManager;

    

    constructor(address _router, address _poolManager, address _permit2, address _positionManager) {
        router = UniversalRouter(payable(_router));
        poolManager = IPoolManager(_poolManager);
        permit2 = IPermit2(_permit2);
        positionManager = IPositionManager(_positionManager);
    }

    function swapYourTokenForEth() external {
        address myToken = 0x2bfe18030b72e67106F4af8750b54d684781D2Ff;
        address ethAddress = address(0); // L'adresse WETH de l'évaluateur
        uint256 amountIn = IERC20(myToken).balanceOf(address(this)) / 100;
        PoolKey memory key = PoolKey({
            currency0: Currency.wrap(ethAddress), //ETH
            currency1: Currency.wrap(address(0x2bfe18030b72e67106F4af8750b54d684781D2Ff)), //Your token
            fee: 500,
            tickSpacing: 10,
            hooks: IHooks(address(0))// No hooks needed for this swap
        });
        IERC20(Currency.unwrap(key.currency1)).approve(address(permit2), amountIn);
        permit2.approve(Currency.unwrap(key.currency1), address(router), uint160(amountIn), uint48(block.timestamp + 100));
        bytes memory commands = abi.encodePacked(uint8(Commands.V4_SWAP));
        bytes memory actions = abi.encodePacked(uint8(Actions.SWAP_EXACT_IN_SINGLE),uint8(Actions.SETTLE_ALL),uint8(Actions.TAKE_ALL));
        bytes[] memory params = new bytes[](3);
        params[0] = abi.encode(IV4Router.ExactInputSingleParams({
            poolKey: key,
            zeroForOne: false,            
            amountIn: uint128(amountIn),          
            amountOutMinimum: 0, 
            hookData: bytes("")             
        }));
        params[1] = abi.encode(key.currency1, amountIn);
        params[2] = abi.encode(key.currency0, 0);
        bytes[] memory inputs = new bytes[](1);
        inputs[0] = abi.encode(actions, params);
        uint256 deadline = block.timestamp + 60;
        router.execute(commands, inputs, deadline);

    }

    function swapYourTokenForDummyToken() external {
        // Similar implementation to swapYourTokenForEth but swapping for the dummy token instead
        address myToken = 0x2bfe18030b72e67106F4af8750b54d684781D2Ff;
        address dummyTokenAddress = 0x1551748A9EF2B1FA36Bf98DcaFb16036B83022b8;
        address ethAddress = address(0); // L'adresse WETH de l'évaluateur
        uint256 amountIn = IERC20(myToken).balanceOf(address(this)) / 100;
        PoolKey memory key1 = PoolKey({
            currency0: Currency.wrap(ethAddress), //ETH
            currency1: Currency.wrap(address(0x2bfe18030b72e67106F4af8750b54d684781D2Ff)),
            fee: 500,
            tickSpacing: 10,
            hooks: IHooks(address(0))
        });
        PoolKey memory key2 = PoolKey({
            currency0: Currency.wrap(ethAddress), 
            currency1: Currency.wrap(dummyTokenAddress), //Dummy token
            fee: 500,
            tickSpacing: 10,
            hooks: IHooks(address(0))// No hooks needed for this swap
        });
        IERC20(Currency.unwrap(key1.currency1)).approve(address(permit2), amountIn);
        permit2.approve(Currency.unwrap(key1.currency1), address(router), uint160(amountIn), uint48(block.timestamp + 100));
        bytes memory commands = abi.encodePacked(uint8(Commands.V4_SWAP));
        bytes memory actions = abi.encodePacked(uint8(Actions.SWAP_EXACT_IN_SINGLE),uint8(Actions.SWAP_EXACT_IN_SINGLE),uint8(Actions.SETTLE_ALL),uint8(Actions.TAKE_ALL));
        bytes[] memory params = new bytes[](4);
        params[0] = abi.encode(IV4Router.ExactInputSingleParams({
            poolKey: key1,
            zeroForOne: false,            
            amountIn: uint128(amountIn),          
            amountOutMinimum: 0, 
            hookData: bytes("")             
        }));
        params[1] = abi.encode(IV4Router.ExactInputSingleParams({
            poolKey: key2,
            zeroForOne: true,            
            amountIn: 0,          
            amountOutMinimum: 0, 
            hookData: bytes("")             
        }));
        params[2] = abi.encode(key1.currency1, amountIn);
        params[3] = abi.encode(key2.currency1, 0);
        bytes[] memory inputs = new bytes[](1);
        inputs[0] = abi.encode(actions, params);
        uint256 deadline = block.timestamp + 60;
        router.execute(commands, inputs, deadline);
    }

    function addLiquidity() external {
        IPositionManager posm = positionManager;
        uint128 liquidityToAdd = 1e15;
        uint256 amount0Max = 0.001 ether;
        uint256 amount1Max = 10 * 10**18; 
        address myToken = 0x2bfe18030b72e67106F4af8750b54d684781D2Ff;
        // Implement the logic to add liquidity to the pool
        bytes memory actions = abi.encodePacked(uint8(Actions.INCREASE_LIQUIDITY), uint8(Actions.SETTLE_PAIR));
        bytes[] memory params = new bytes[](2);
        PoolKey memory key = PoolKey({
            currency0: Currency.wrap(address(0)), //ETH
            currency1: Currency.wrap(myToken), //Your token
            fee: 500,
            tickSpacing: 10,
            hooks: IHooks(address(0))
        });
        IERC20(myToken).approve(address(permit2), amount1Max);
        permit2.approve(myToken, address(positionManager), uint160(amount1Max), uint48(block.timestamp + 100));
        params[0] = abi.encode(22953, liquidityToAdd, amount0Max, amount1Max, "");
        params[1] = abi.encode(key.currency0, key.currency1);
        uint256 deadline = block.timestamp + 120;
        posm.modifyLiquidities{value: amount0Max}(abi.encode(actions, params), deadline);
    }

    function withdrawLiquidity() external {
        // Implement the logic to withdraw liquidity from the pool
    }

    receive() external payable {
        // This function allows the contract to receive ETH
    }

    

}