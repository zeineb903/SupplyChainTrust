
// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

contract SupplyChainTrust {

    // ==============================================
    // ROLES POSSIBLES
    // ==============================================

    enum Role {
        Aucun,
        Fournisseur,
        Fabricant,
        Distributeur,
        Detaillant,
        OrganismeControle
    }

    // ==============================================
    // STRUCTURES
    // ==============================================

    struct Acteur {
        string nom;
        Role role;
        bool estEnregistre;
    }

    struct Etape {
        string nomEtape;
        address acteur;
        string localisation;
        uint timestamp;
        string commentaire;
        bool estVerifiee;
    }

    struct Produit {
        string referenceProduit;
        string description;
        address createur;
        address proprietaireActuel;
        uint dateCreation;
        Etape[] parcours;
        bool estActif;
    }

    // ==============================================
    // VARIABLES DU CONTRAT
    // ==============================================

    address public administrateur;

    mapping(address => Acteur) public acteurs;
    mapping(uint => Produit) public produits;

    uint public prochainIdProduit;

    // ==============================================
    // EVENEMENTS
    // ==============================================

    event ActeurEnregistre(
        address compte,
        string nom,
        Role role
    );

    event ProduitCree(
        uint idProduit,
        string referenceProduit,
        address createur
    );

    event EtapeAjoutee(
        uint idProduit,
        string nomEtape,
        address acteur
    );

    event ProprietaireChange(
        uint idProduit,
        address ancien,
        address nouveau
    );

    event ProduitRetire(uint idProduit);

    // ==============================================
    // CONSTRUCTEUR
    // ==============================================

    constructor() {
        administrateur = msg.sender;
    }

    // ==============================================
    // GESTION DES ACTEURS
    // ==============================================

    function enregistrerActeur(
        address compte,
        string memory nom,
        Role role
    ) public {

        acteurs[compte] = Acteur({
            nom: nom,
            role: role,
            estEnregistre: true
        });

        emit ActeurEnregistre(compte, nom, role);
    }

    function modifierRole(
        address compte,
        Role nouveauRole
    ) public {

        acteurs[compte].role = nouveauRole;
    }

    // ==============================================
    // CREATION DE PRODUIT
    // ==============================================

    function creerProduit(
        string memory referenceProduit,
        string memory description
    ) public returns (uint) {

        uint id = prochainIdProduit;

        // Initialisation directe du produit dans le stockage.
        // Le tableau parcours est automatiquement vide.
        Produit storage p = produits[id];

        p.referenceProduit = referenceProduit;
        p.description = description;
        p.createur = msg.sender;
        p.proprietaireActuel = msg.sender;
        p.dateCreation = block.timestamp;
        p.estActif = true;

        _ajouterEtape(
            id,
            "Creation",
            msg.sender,
            "",
            "Produit enregistre",
            true
        );

        emit ProduitCree(
            id,
            referenceProduit,
            msg.sender
        );

        prochainIdProduit++;

        return id;
    }

    // ==============================================
    // TRANSFERT DE PRODUIT
    // ==============================================

    function transfererProduit(
        uint idProduit,
        address nouveauProprietaire,
        string memory etapeNom,
        string memory localisation
    ) public {

        Produit storage p = produits[idProduit];

        p.proprietaireActuel = nouveauProprietaire;

        _ajouterEtape(
            idProduit,
            etapeNom,
            msg.sender,
            localisation,
            "Transfere",
            false
        );

        emit ProprietaireChange(
            idProduit,
            msg.sender,
            nouveauProprietaire
        );
    }

    // ==============================================
    // AJOUTER UNE ETAPE
    // ==============================================

    function ajouterEtape(
        uint idProduit,
        string memory nomEtape,
        string memory localisation,
        string memory commentaire
    ) public {

        _ajouterEtape(
            idProduit,
            nomEtape,
            msg.sender,
            localisation,
            commentaire,
            false
        );
    }

    // ==============================================
    // VERIFICATION D'UNE ETAPE
    // ==============================================

    function verifierEtape(
        uint idProduit,
        uint indexEtape
    ) public {

        Produit storage p = produits[idProduit];

        p.parcours[indexEtape].estVerifiee = true;
        p.parcours[indexEtape].commentaire = "Verifie";
    }

    // ==============================================
    // FONCTION INTERNE : AJOUTER UNE ETAPE
    // ==============================================

    function _ajouterEtape(
        uint idProduit,
        string memory nomEtape,
        address acteur,
        string memory localisation,
        string memory commentaire,
        bool verifiee
    ) internal {

        Produit storage p = produits[idProduit];

        p.parcours.push(Etape({
            nomEtape: nomEtape,
            acteur: acteur,
            localisation: localisation,
            timestamp: block.timestamp,
            commentaire: commentaire,
            estVerifiee: verifiee
        }));

        emit EtapeAjoutee(
            idProduit,
            nomEtape,
            acteur
        );
    }

    // ==============================================
    // CONSULTATION DE L'HISTORIQUE
    // ==============================================

    function obtenirParcours(
        uint idProduit
    ) public view returns (Etape[] memory) {

        return produits[idProduit].parcours;
    }

    function obtenirProprietaire(
        uint idProduit
    ) public view returns (address) {

        return produits[idProduit].proprietaireActuel;
    }

    // ==============================================
    // SUPPRESSION DE PRODUIT
    // ==============================================

    function retirerProduit(uint idProduit) public {

        delete produits[idProduit];

        emit ProduitRetire(idProduit);
    }

    // ==============================================
    // GESTION ADMINISTRATEUR
    // ==============================================

    function changerAdministrateur(
        address nouveauAdmin
    ) public {

        administrateur = nouveauAdmin;
    }
}

