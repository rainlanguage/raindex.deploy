// SPDX-License-Identifier: LicenseRef-DCL-1.0
// SPDX-FileCopyrightText: Copyright (c) 2020 Rain Open Source Software Ltd
pragma solidity =0.8.25;

import {RainDeployVerifyDeclaration} from "rain-deploy-0.1.47/src/abstract/RainDeployVerifyDeclaration.sol";
import {DeployDeclaration, DeploySuite} from "rain-deploy-0.1.47/src/abstract/RainDeploySuitesBase.sol";
import {LibRainDeploy} from "rain-deploy-0.1.47/src/lib/LibRainDeploy.sol";
import {RaindexDeploySuites, NoSourceForSuite} from "../../src/abstract/RaindexDeploySuites.sol";

contract RaindexDeployDeclarationTest is RaindexDeploySuites, RainDeployVerifyDeclaration {
    /// @param suite The suite key.
    /// @return The declared source of `suite`.
    function externalSourceCreationCode(string memory suite) external view returns (bytes memory) {
        return declaration().sourceCreationCode(suite);
    }

    /// `script/Build.sol` regenerates an unanchorable candidate from its declared source.
    function testCandidateCreationCodeIsTheDeclaredSource() external view {
        DeployDeclaration memory d = declaration();
        for (uint256 i = 0; i < d.candidates.length; i++) {
            DeploySuite memory suite = d.candidates[i].snapshot;
            assertEq(keccak256(d.sourceCreationCode(suite.suite)), keccak256(suite.creationCode), suite.suite);
        }
    }

    function testSourceCreationCodeRefusesAnUndeclaredSuite(string memory suite) external {
        DeployDeclaration memory d = declaration();
        for (uint256 i = 0; i < d.candidates.length; i++) {
            vm.assume(keccak256(bytes(suite)) != keccak256(bytes(d.candidates[i].snapshot.suite)));
        }
        vm.expectRevert(abi.encodeWithSelector(NoSourceForSuite.selector, suite));
        this.externalSourceCreationCode(suite);
    }

    /// @param networks A roster.
    /// @param network A network name.
    /// @return Whether `networks` holds `network`.
    function holds(string[] memory networks, string memory network) internal pure returns (bool) {
        for (uint256 i = 0; i < networks.length; i++) {
            if (keccak256(bytes(networks[i])) == keccak256(bytes(network))) {
                return true;
            }
        }
        return false;
    }

    /// Every released suite is declared on every supported network, `zerog`
    /// included, so any can be dispatched there: no release keeps a narrower
    /// roster than the catalogue.
    function testEveryReleaseIsDeployableOnEverySupportedNetwork() external view {
        DeployDeclaration memory d = declaration();
        string[] memory supported = LibRainDeploy.supportedNetworks();
        assertTrue(holds(supported, LibRainDeploy.ZEROG));
        assertGt(d.released.length, 0);
        for (uint256 i = 0; i < d.released.length; i++) {
            for (uint256 n = 0; n < supported.length; n++) {
                assertTrue(
                    requiresSuiteOn(d.released[i], supported[n]),
                    string.concat(d.released[i].suite, " on ", supported[n])
                );
            }
        }
    }
}
