# Remember

Remember est une app pour Mac. Elle te montre ce qui occupe ton disque, dossier par dossier et fichier par fichier, et depuis quand tu ne t'en sers plus.

## Ce que fait l'app aujourd'hui

Tu lances l'analyse de ton dossier personnel. Remember lit la taille, les dates et le type de chaque fichier. Elle ne lit pas leur contenu et ne modifie rien.

Tu choisis ensuite une vue :

- **Par dossier** : tes dossiers du plus lourd au plus léger. Tu cliques sur un dossier pour l'ouvrir, et sur le chemin en haut pour remonter.
- **Par fichier** : tes 300 plus gros fichiers personnels, avec le dossier où ils se trouvent.

Un filtre te montre ce que tu as utilisé ces 7 derniers jours, il y a 1 à 2 semaines, il y a 2 semaines à 1 mois, il y a 1 mois à 1 an, ou il y a plus d'un an. La date retenue est la plus récente entre la dernière ouverture et la dernière modification.

Remember liste tes images, vidéos, sons, PDF, documents, présentations, tableurs et archives. Le reste apparaît autrement :

- **Le code** (projets de développement) : tu vois les dossiers qui en contiennent le plus, pas chaque fichier.
- **Les données des apps** (Bibliothèque, dossiers cachés) : tu vois leur taille, sans action possible.
- **La photothèque Photos et les apps** : chacune forme un seul bloc, marqué « Géré par Photos » ou « Application ».

## Ce qui arrive ensuite

Ces fonctions sont prévues. Elles ne sont pas encore dans l'app.

- Une fiche pour chaque disque externe, pour reconnaître tes disques même s'ils se ressemblent.
- Au branchement d'un disque : son espace libre, et une proposition de déplacer tes fichiers inutilisés vers lui.
- Un déplacement vérifié, puis une trace qui te dit, par exemple : « ta vidéo a été déplacée sur le disque XYW le 3 décembre, branche-le pour la retrouver ».

## Installer l'app

Il n'existe pas encore de version à télécharger. Pour l'essayer, tu compiles l'app toi-même.

Il te faut macOS 14 ou plus récent, et les outils de compilation d'Apple (Xcode ou les Command Line Tools, avec Swift 6).

Dans le Terminal, depuis le dossier du projet :

```bash
swift build -c release
mkdir -p build/Remember.app/Contents/MacOS
cp .build/release/Remember build/Remember.app/Contents/MacOS/
cp Resources/Info.plist build/Remember.app/Contents/
codesign --force -s - build/Remember.app
open build/Remember.app
```

Au premier lancement, macOS te demande si Remember peut accéder à tes dossiers Documents, Bureau et Téléchargements. Pour une analyse complète, donne-lui aussi l'accès complet au disque dans Réglages Système › Confidentialité et sécurité.

## Tes données

Remember fonctionne sans connexion Internet. Tes noms de fichiers, tes tailles et tes dates restent sur ton Mac.

## Licence

Le code est publié sous la licence [PolyForm Noncommercial 1.0.0](LICENSE.md).

Tu peux utiliser, modifier et partager Remember gratuitement pour un usage personnel ou non commercial. Tout usage commercial demande l'accord écrit du propriétaire : vendre l'app, l'intégrer à un produit ou un service payant, ou l'utiliser dans une entreprise. Pour une demande d'usage commercial, écris à aamsylla@gmail.com.

Le code est ouvert à la lecture. Remember n'est pas un logiciel « open source » au sens de l'Open Source Initiative, qui exige d'autoriser l'usage commercial.
