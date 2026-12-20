// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

contract SupplyChainTrust_Securise {

    enum Role {
        Aucun,
        Fournisseur,
        Fabricant,
        Distributeur,
        Detaillant,
        OrganismeControle
    }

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

    address public administrateur;
    mapping(address => Acteur) public acteurs;
    mapping(uint => Produit) public produits;
    uint public prochainIdProduit;

    event ActeurEnregistre(address compte, string nom, Role role);
    event ProduitCree(uint idProduit, string referenceProduit, address createur);
    event EtapeAjoutee(uint idProduit, string nomEtape, address acteur);
    event ProprietaireChange(uint idProduit, address ancien, address nouveau);
    event ProduitRetire(uint idProduit);
    // Nouveaux evenements : chaque changement sensible laisse une trace
    event RoleModifie(address compte, Role ancienRole, Role nouveauRole);
    event EtapeVerifiee(uint idProduit, uint indexEtape, address verificateur);
    event AdministrateurChange(address ancien, address nouveau);

    constructor() {
        administrateur = msg.sender;
    }

    // ---------- CONTROLES REUTILISABLES (modifiers) ----------

    // CORRECTION F1, F2, F8 : seul l'administrateur passe ce controle
    modifier seulementAdmin() {
        require(msg.sender == administrateur, "Reserve a l'administrateur");
        _;
    }

    // CORRECTION F10 : on refuse les produits qui n'existent pas
    modifier produitExistant(uint idProduit) {
        require(idProduit < prochainIdProduit, "Produit inexistant");
        _;
    }

    // CORRECTION F10 : on refuse les produits retires
    modifier produitActif(uint idProduit) {
        require(produits[idProduit].estActif, "Produit retire");
        _;
    }

    // CORRECTION F4, F5 : seul le proprietaire actuel passe ce controle
    modifier seulementProprietaire(uint idProduit) {
        require(
            produits[idProduit].proprietaireActuel == msg.sender,
            "Reserve au proprietaire du produit"
        );
        _;
    }

    function _aRole(address compte, Role r) internal view returns (bool) {
        return acteurs[compte].estEnregistre && acteurs[compte].role == r;
    }

    // ---------- GESTION DES ACTEURS ----------

    // CORRECTION F1 : reservee a l'administrateur + validation des entrees (F10)
    function enregistrerActeur(
        address compte,
        string memory nom,
        Role role
    ) public seulementAdmin {
        require(compte != address(0), "Adresse nulle interdite");
        require(bytes(nom).length > 0, "Nom vide interdit");
        require(role != Role.Aucun, "Role invalide");
        require(!acteurs[compte].estEnregistre, "Acteur deja enregistre");

        acteurs[compte] = Acteur({
            nom: nom,
            role: role,
            estEnregistre: true
        });

        emit ActeurEnregistre(compte, nom, role);
    }

    // CORRECTION F2 : reservee a l'administrateur, acteur existant, evenement emis
    function modifierRole(
        address compte,
        Role nouveauRole
    ) public seulementAdmin {
        require(acteurs[compte].estEnregistre, "Acteur inconnu");
        require(nouveauRole != Role.Aucun, "Role invalide");

        Role ancienRole = acteurs[compte].role;
        acteurs[compte].role = nouveauRole;

        emit RoleModifie(compte, ancienRole, nouveauRole);
    }

    // ---------- CREATION DE PRODUIT ----------

    // CORRECTION F3 : seuls un Fournisseur ou un Fabricant enregistres peuvent creer
    function creerProduit(
        string memory referenceProduit,
        string memory description
    ) public returns (uint) {
        require(
            _aRole(msg.sender, Role.Fournisseur) || _aRole(msg.sender, Role.Fabricant),
            "Acteur non autorise a creer un produit"
        );
        require(bytes(referenceProduit).length > 0, "Reference vide interdite");

        uint id = prochainIdProduit;

        Produit storage p = produits[id];
        p.referenceProduit = referenceProduit;
        p.description = description;
        p.createur = msg.sender;
        p.proprietaireActuel = msg.sender;
        p.dateCreation = block.timestamp;
        p.estActif = true;

        // CORRECTION F3 : l'etape de creation n'est plus certifiee d'office (false)
        _ajouterEtape(id, "Creation", msg.sender, "", "Produit enregistre", false);

        emit ProduitCree(id, referenceProduit, msg.sender);

        prochainIdProduit++;

        return id;
    }

    // ---------- TRANSFERT DE PRODUIT ----------

    // CORRECTION F4 : seul le proprietaire actuel peut transferer, vers un acteur enregistre
    // CORRECTION F9 : l'evenement utilise le vrai ancien proprietaire
    function transfererProduit(
        uint idProduit,
        address nouveauProprietaire,
        string memory etapeNom,
        string memory localisation
    )
        public
        produitExistant(idProduit)
        produitActif(idProduit)
        seulementProprietaire(idProduit)
    {
        require(nouveauProprietaire != address(0), "Adresse nulle interdite");
        require(nouveauProprietaire != msg.sender, "Transfert vers soi-meme interdit");
        require(acteurs[nouveauProprietaire].estEnregistre, "Destinataire non enregistre");
        require(
            acteurs[nouveauProprietaire].role != Role.OrganismeControle,
            "Un organisme de controle ne peut pas posseder un produit"
        );
        require(bytes(etapeNom).length > 0, "Nom d'etape vide interdit");

        Produit storage p = produits[idProduit];

        address ancienProprietaire = p.proprietaireActuel;
        p.proprietaireActuel = nouveauProprietaire;

        _ajouterEtape(idProduit, etapeNom, msg.sender, localisation, "Transfere", false);

        emit ProprietaireChange(idProduit, ancienProprietaire, nouveauProprietaire);
    }

    // ---------- AJOUTER UNE ETAPE ----------

    // CORRECTION F5 : seul le proprietaire du produit peut ajouter une etape
    function ajouterEtape(
        uint idProduit,
        string memory nomEtape,
        string memory localisation,
        string memory commentaire
    )
        public
        produitExistant(idProduit)
        produitActif(idProduit)
        seulementProprietaire(idProduit)
    {
        require(bytes(nomEtape).length > 0, "Nom d'etape vide interdit");

        _ajouterEtape(idProduit, nomEtape, msg.sender, localisation, commentaire, false);
    }

    // ---------- VERIFICATION D'UNE ETAPE ----------

    // CORRECTION F6 : reservee aux organismes de controle enregistres.
    // Le commentaire d'origine n'est plus ecrase (historique preserve).
    function verifierEtape(
        uint idProduit,
        uint indexEtape
    ) public produitExistant(idProduit) produitActif(idProduit) {
        require(
            _aRole(msg.sender, Role.OrganismeControle),
            "Reserve a un organisme de controle"
        );

        Produit storage p = produits[idProduit];

        require(indexEtape < p.parcours.length, "Etape inexistante");
        require(!p.parcours[indexEtape].estVerifiee, "Etape deja verifiee");

        p.parcours[indexEtape].estVerifiee = true;

        emit EtapeVerifiee(idProduit, indexEtape, msg.sender);
    }

    // ---------- FONCTION INTERNE ----------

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

        emit EtapeAjoutee(idProduit, nomEtape, acteur);
    }

    // ---------- CONSULTATION ----------

    function obtenirParcours(
        uint idProduit
    ) public view produitExistant(idProduit) returns (Etape[] memory) {
        return produits[idProduit].parcours;
    }

    function obtenirProprietaire(
        uint idProduit
    ) public view produitExistant(idProduit) returns (address) {
        return produits[idProduit].proprietaireActuel;
    }

    // ---------- RETRAIT DE PRODUIT ----------

    // CORRECTION F7 : plus de "delete". Le produit est seulement desactive,
    // son historique reste intact. Reserve au proprietaire ou a l'administrateur.
    function retirerProduit(
        uint idProduit
    ) public produitExistant(idProduit) produitActif(idProduit) {
        require(
            msg.sender == administrateur ||
            msg.sender == produits[idProduit].proprietaireActuel,
            "Non autorise a retirer ce produit"
        );

        produits[idProduit].estActif = false;

        emit ProduitRetire(idProduit);
    }

    // ---------- ADMINISTRATION ----------

    // CORRECTION F8 : reservee a l'administrateur actuel, adresse nulle refusee
    function changerAdministrateur(
        address nouveauAdmin
    ) public seulementAdmin {
        require(nouveauAdmin != address(0), "Adresse nulle interdite");
        require(nouveauAdmin != administrateur, "Deja administrateur");

        address ancien = administrateur;
        administrateur = nouveauAdmin;

        emit AdministrateurChange(ancien, nouveauAdmin);
    }
}
