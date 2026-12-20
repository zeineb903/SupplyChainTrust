
# SupplyChainTrust : audit et sécurisation d'une chaîne d'approvisionnement décentralisée

> **Avertissement.** Le contrat `SupplyChainTrust_vulnerable.sol` contient des vulnérabilités **volontaires**. Ne jamais le déployer sur un réseau principal. Les attaques de ce dépôt sont destinées à un usage pédagogique, dans un environnement de test local.

Projet du module *Sécurité Blockchain et Contrats Intelligents*.

## Contexte

SupplyChainTrust est un système de traçabilité de produits sur blockchain. Des acteurs enregistrés (fournisseur, fabricant, distributeur, détaillant, organisme de contrôle) créent des produits, se les transfèrent, ajoutent des étapes datées à leur historique et font vérifier ces étapes par un organisme de contrôle.

Le travail consiste à auditer un contrat vulnérable, à démontrer ses failles avec un contrat attaquant, à proposer une version sécurisée, puis à prouver que les attaques échouent.

## Contenu du dépôt

```
src/
  SupplyChainTrust_vulnerable.sol   Contrat à auditer (10 failles volontaires)
  SupplyChainTrust_Attaquant.sol    Contrat d'attaque (8 fonctions d'exploitation)
  SupplyChainTrust_Securise.sol     Version corrigée
test/
  Vulnerable.t.sol                  8 tests : chaque attaque réussit sur le contrat vulnérable
  Securise.t.sol                    21 tests : attaques bloquées, fonctions légitimes, historique protégé
foundry.toml                        Configuration (Solidity 0.8.20)
```

Le rapport complet (`Rapport_SupplyChainTrust.docx`) et la présentation accompagnent ce dépôt.

## Prérequis

- [Foundry](https://getfoundry.sh) (version testée : forge 1.11.0)
- Git

Installation de Foundry sous Linux, macOS, WSL ou Git Bash :

```bash
curl -L https://foundry.paradigm.xyz | bash
foundryup
```

## Lancer les tests

```bash
git clone <URL_DU_DEPOT>
cd <NOM_DU_DEPOT>
forge install foundry-rs/forge-std   # seulement si le dossier lib/ est vide
forge build
forge test -vv
forge coverage
```

Résultat attendu : `29 tests passed, 0 failed`.

Dans `Vulnerable.t.sol`, un test réussi signifie que **l'attaque a réussi**. Dans `Securise.t.sol`, un test réussi signifie que **l'attaque est bloquée** ou que la fonction légitime fonctionne.

## Les failles

| N° | Fonction | Problème | Correction dans la version sécurisée |
|---|---|---|---|
| F1 | `enregistrerActeur` | N'importe qui s'enregistre avec n'importe quel rôle | Réservée à l'administrateur |
| F2 | `modifierRole` | N'importe qui modifie un rôle, sans trace | Réservée à l'administrateur, événement `RoleModifie` |
| F3 | `creerProduit` | Création ouverte à tous, étape de création vérifiée d'office | Réservée aux fournisseurs et fabricants enregistrés, étape non vérifiée |
| F4 | `transfererProduit` | Vol de produit | Réservée au propriétaire, destinataire enregistré |
| F5 | `ajouterEtape` | Fausses étapes dans l'historique | Réservée au propriétaire du produit |
| F6 | `verifierEtape` | Certification par n'importe qui, commentaire écrasé | Réservée aux organismes de contrôle, événement `EtapeVerifiee` |
| F7 | `retirerProduit` | `delete` efface le produit et son historique | Désactivation (`estActif = false`), historique conservé |
| F8 | `changerAdministrateur` | Prise de contrôle par n'importe qui | Réservée à l'administrateur, événement `AdministrateurChange` |
| F9 | `transfererProduit` | Événement avec le mauvais « ancien propriétaire » | Lecture du vrai propriétaire avant modification |
| F10 | plusieurs | Entrées non validées | Adresse nulle, noms vides, produits inexistants ou retirés refusés |

## Résultats

- Les 8 attaques réussissent sur le contrat vulnérable et sont toutes bloquées par le contrat sécurisé.
- 29 tests Foundry réussis (8 + 21), 0 échoué.
- Couverture : 95 % des lignes. La couverture des branches du contrat sécurisé est de 60 %.

## Reproduire les attaques dans Remix

1. Compiler les trois contrats avec Solidity 0.8.20 dans [Remix IDE](https://remix.ethereum.org), environnement Remix VM.
2. Déployer le contrat cible, puis `SupplyChainTrust_Attaquant` avec l'adresse de ce contrat dans `adresseCible`.
3. Appeler les fonctions de l'attaquant et relire l'état du contrat cible.

## Limites

- L'administrateur reste une autorité unique. Un portefeuille multi-signatures serait préférable.
- Le contrat prouve qui a écrit une information, pas qu'elle est vraie.
- Le comportement erroné de F9 sur le contrat vulnérable n'est pas démontré par un test.


