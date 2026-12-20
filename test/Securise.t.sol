
// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {Test} from "forge-std/Test.sol";
import {Vm} from "forge-std/Vm.sol";
import {SupplyChainTrust_Securise} from "../src/SupplyChainTrust_Securise.sol";
import {SupplyChainTrust_Attaquant} from "../src/SupplyChainTrust_Attaquant.sol";

// Ces tests prouvent que le contrat SECURISE resiste aux attaques.
// Un test "PASS" signifie ici : l'attaque est bloquee, ou la fonction legitime marche.
contract SecuriseTest is Test {
    SupplyChainTrust_Securise cible;
    SupplyChainTrust_Attaquant attaquant;

    address fournisseur = address(0xB0B);
    address fabricant = address(0xFAB);
    address controleur = address(0xC0DE);
    address victime = address(0xBAD);

    function setUp() public {
        // Le deployeur (ce contrat de test) devient l'administrateur.
        cible = new SupplyChainTrust_Securise();
        attaquant = new SupplyChainTrust_Attaquant(address(cible));

        // L'administrateur enregistre trois acteurs legitimes.
        cible.enregistrerActeur(
            fournisseur,
            "Fournisseur Legitime",
            SupplyChainTrust_Securise.Role.Fournisseur
        );

        cible.enregistrerActeur(
            fabricant,
            "Fabricant Legitime",
            SupplyChainTrust_Securise.Role.Fabricant
        );

        cible.enregistrerActeur(
            controleur,
            "Controleur Legitime",
            SupplyChainTrust_Securise.Role.OrganismeControle
        );

        // Produit legitime d'id 0, cree par le fournisseur.
        vm.prank(fournisseur);
        cible.creerProduit("REF001", "Produit authentique");
    }

    // Transfert legitime du produit 0 : fournisseur -> fabricant
    function _transfert() internal {
        vm.prank(fournisseur);
        cible.transfererProduit(0, fabricant, "Expedition", "Paris");
    }

    // ============ ATTAQUES REJETEES (F1 a F8) ============

    function test_F1_attaque_bloquee() public {
        vm.expectRevert("Reserve a l'administrateur");
        attaquant.usurperRole(victime);

        (, , bool ok) = cible.acteurs(victime);
        assertFalse(ok);
    }

    function test_F2_attaque_bloquee() public {
        vm.expectRevert("Reserve a l'administrateur");
        attaquant.modifierRoleVictime(fournisseur);

        (, SupplyChainTrust_Securise.Role role, ) =
            cible.acteurs(fournisseur);

        assertEq(uint8(role), 1);
    }

    function test_F3_attaque_bloquee() public {
        vm.expectRevert("Acteur non autorise a creer un produit");
        attaquant.creerProduitFake("FAKE001", "Produit contrefait");

        assertEq(cible.prochainIdProduit(), 1);
    }

    function test_F4_attaque_bloquee() public {
        vm.expectRevert("Reserve au proprietaire du produit");
        attaquant.volerProduit(0, address(attaquant));

        assertEq(cible.obtenirProprietaire(0), fournisseur);
    }

    function test_F5_attaque_bloquee() public {
        vm.expectRevert("Reserve au proprietaire du produit");
        attaquant.ajouterFausseEtape(0);

        assertEq(cible.obtenirParcours(0).length, 1);
    }

    function test_F6_attaque_bloquee() public {
        vm.expectRevert("Reserve a un organisme de controle");
        attaquant.certifierSansControle(0, 0);

        SupplyChainTrust_Securise.Etape[] memory e =
            cible.obtenirParcours(0);

        assertFalse(e[0].estVerifiee);
    }

    function test_F7_attaque_bloquee() public {
        vm.expectRevert("Non autorise a retirer ce produit");
        attaquant.supprimerProduit(0);

        (, , , , , bool actif) = cible.produits(0);

        assertTrue(actif);
        assertEq(cible.obtenirParcours(0).length, 1);
    }

    function test_F8_attaque_bloquee() public {
        vm.expectRevert("Reserve a l'administrateur");
        attaquant.prendreAdministration(victime);

        assertEq(cible.administrateur(), address(this));
    }

    // ============ F9 : evenement de transfert correct ============

    function test_F9_evenement_ancien_proprietaire() public {
        vm.recordLogs();

        _transfert();

        Vm.Log[] memory logs = vm.getRecordedLogs();

        // logs[0] = EtapeAjoutee, logs[1] = ProprietaireChange
        assertEq(logs.length, 2);

        (uint256 idProduit, address ancien, address nouveau) =
            abi.decode(logs[1].data, (uint256, address, address));

        assertEq(idProduit, 0);
        assertEq(ancien, fournisseur);
        assertEq(nouveau, fabricant);
    }

    // ============ F10 : validation des entrees ============

    function test_F10_adresse_nulle_refusee() public {
        vm.expectRevert("Adresse nulle interdite");

        cible.enregistrerActeur(
            address(0),
            "Inconnu",
            SupplyChainTrust_Securise.Role.Fournisseur
        );
    }

    function test_F10_nom_vide_refuse() public {
        vm.expectRevert("Nom vide interdit");

        cible.enregistrerActeur(
            victime,
            "",
            SupplyChainTrust_Securise.Role.Fournisseur
        );
    }

    function test_F10_destinataire_non_enregistre_refuse() public {
        vm.expectRevert("Destinataire non enregistre");

        vm.prank(fournisseur);
        cible.transfererProduit(0, victime, "Expedition", "Paris");
    }

    function test_F10_produit_inexistant_refuse() public {
        vm.expectRevert("Produit inexistant");

        cible.obtenirProprietaire(99);
    }

    // ============ FONCTIONS LEGITIMES ============

    function test_legitime_creation_etape_non_verifiee() public {
        SupplyChainTrust_Securise.Etape[] memory e =
            cible.obtenirParcours(0);

        assertEq(e.length, 1);
        assertEq(e[0].nomEtape, "Creation");
        assertEq(e[0].acteur, fournisseur);
        assertFalse(e[0].estVerifiee);
        assertEq(cible.obtenirProprietaire(0), fournisseur);
    }

    function test_legitime_transfert_par_le_proprietaire() public {
        _transfert();

        assertEq(cible.obtenirProprietaire(0), fabricant);

        SupplyChainTrust_Securise.Etape[] memory e =
            cible.obtenirParcours(0);

        assertEq(e.length, 2);
        assertEq(e[1].nomEtape, "Expedition");
        assertEq(e[1].localisation, "Paris");
    }

    function test_legitime_verification_par_controleur() public {
        _transfert();

        vm.prank(controleur);
        cible.verifierEtape(0, 1);

        SupplyChainTrust_Securise.Etape[] memory e =
            cible.obtenirParcours(0);

        assertTrue(e[1].estVerifiee);
        assertEq(e[1].commentaire, "Transfere");
    }

    function test_legitime_retrait_conserve_historique() public {
        _transfert();

        vm.prank(fabricant);
        cible.retirerProduit(0);

        (string memory refProduit, , , , , bool actif) =
            cible.produits(0);

        assertFalse(actif);
        assertEq(refProduit, "REF001");
        assertEq(cible.obtenirParcours(0).length, 2);
    }

    function test_legitime_administrateur_change_administrateur() public {
        cible.changerAdministrateur(victime);

        assertEq(cible.administrateur(), victime);
    }

    // ============ HISTORIQUE PROTEGE ============

    function test_historique_conserve_si_admin_retire() public {
        cible.retirerProduit(0);

        (, , , , , bool actif) = cible.produits(0);

        assertFalse(actif);
        assertEq(cible.obtenirParcours(0).length, 1);
    }

    function test_produit_retire_non_modifiable() public {
        vm.prank(fournisseur);
        cible.retirerProduit(0);

        vm.expectRevert("Produit retire");

        vm.prank(fournisseur);
        cible.ajouterEtape(0, "Etape", "Lieu", "Commentaire");
    }

    function test_etape_deja_verifiee_non_reverifiable() public {
        _transfert();

        vm.prank(controleur);
        cible.verifierEtape(0, 1);

        vm.expectRevert("Etape deja verifiee");

        vm.prank(controleur);
        cible.verifierEtape(0, 1);
    }
}

