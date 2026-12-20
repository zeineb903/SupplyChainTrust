# SupplyChainTrust
### Audit et sécurisation d'une chaîne d'approvisionnement décentralisée

## Présentation du projet

**SupplyChainTrust** est un projet universitaire réalisé dans le cadre du cours *Sécurité Blockchain et Contrats Intelligents*.

Il consiste à développer et auditer une solution basée sur la blockchain Ethereum permettant d'assurer la traçabilité des produits tout au long de leur chaîne d'approvisionnement.

L'objectif est de garantir la transparence, l'intégrité et la fiabilité des informations enregistrées à chaque étape du parcours d'un produit, depuis les matières premières jusqu'au consommateur final.

## Objectifs

- Assurer la traçabilité des produits sur une blockchain.
- Enregistrer les différentes étapes de la chaîne d'approvisionnement.
- Identifier les acteurs intervenant dans le processus.
- Garantir l'intégrité et la transparence des données.
- Identifier les vulnérabilités des contrats intelligents.
- Étudier les attaques possibles et proposer des mécanismes de sécurisation.
- Tester et évaluer la sécurité des contrats développés.

## Acteurs de la chaîne d'approvisionnement

Le système prend en considération les différents intervenants :

- **Fournisseur :** fournit les matières premières.
- **Fabricant :** transforme les matières premières en produits.
- **Distributeur :** assure le transport et la distribution.
- **Détaillant :** met les produits à disposition des consommateurs.
- **Organisme de contrôle :** effectue les vérifications nécessaires.

## Technologies utilisées

| Technologie | Utilisation |
|---|---|
| Solidity | Développement des contrats intelligents |
| Ethereum | Environnement blockchain |
| Foundry | Compilation et tests |
| Forge | Exécution des tests et analyse de couverture |
| Git / GitHub | Gestion du code source et versionnement |
| Remix IDE | Compilation et déploiement des contrats |

## Structure du projet

```text
SupplyChainTrust/
│
├── src/                  # Contrats intelligents Solidity
├── test/                 # Tests et scénarios d'attaque
├── lib/                  # Bibliothèques et dépendances
├── script/               # Scripts de déploiement (si présents)
├── .github/              # Configuration GitHub Actions
├── foundry.toml          # Configuration Foundry
└── README.md             # Documentation du projet
```

## Installation et utilisation

### Prérequis

- Git
- Foundry
- Rust (si nécessaire à l'installation de Foundry)

### Installation

Cloner le dépôt :

```bash
git clone https://github.com/zeineb903/SupplyChainTrust.git
cd SupplyChainTrust
```

Installer les dépendances :

```bash
forge install
```

### Compilation

```bash
forge build
```

### Exécution des tests

```bash
forge test -vvv
```

### Analyse de couverture des tests

```bash
forge coverage
```

## Audit et sécurité

Une partie importante du projet est consacrée à l'analyse de la sécurité des contrats intelligents.

Le travail comprend notamment :

- L'étude du contrat vulnérable.
- L'identification des faiblesses de sécurité.
- La conception de scénarios d'attaque.
- L'exécution de tests permettant d'évaluer les vulnérabilités.
- L'analyse des résultats et de la couverture du code.

L'objectif est de comprendre les risques liés aux contrats intelligents et d'évaluer les mécanismes permettant de renforcer leur sécurité.

## Contexte académique

**Module :** Sécurité Blockchain et Contrats Intelligents

**Projet :** Audit et sécurisation d'une chaîne d'approvisionnement décentralisée

**Nom :** SupplyChainTrust

---
