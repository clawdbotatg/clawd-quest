//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;
import "./DeployHelpers.s.sol";
import { DeployCLAWDQuest } from "./DeployCLAWDQuest.s.sol";
contract DeployScript is ScaffoldETHDeploy {
  function run() external { DeployCLAWDQuest d = new DeployCLAWDQuest(); d.run(); }
}
