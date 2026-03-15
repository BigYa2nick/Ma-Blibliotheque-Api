-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Hôte : 127.0.0.1:3306
-- Généré le : dim. 15 mars 2026 à 21:12
-- Version du serveur : 9.1.0
-- Version de PHP : 8.3.14

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Base de données : `bibliotheque`
--

DELIMITER $$
--
-- Procédures
--
DROP PROCEDURE IF EXISTS `sp_stats_auteur`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_stats_auteur` (IN `p_id_auteur` INT)   BEGIN
    SELECT COUNT(*) AS nb_ouvrages FROM REDIGER WHERE ID_AUTEUR = p_id_auteur;

    SELECT COUNT(e.ID_EMPRUNT) AS nb_emprunts
    FROM REDIGER r
    JOIN EXEMPLAIRE ex ON r.LIVRE_ID = ex.LIVRE_ID
    JOIN EMPRUNT e     ON ex.REFERENCE = e.REFERENCE
    WHERE r.ID_AUTEUR = p_id_auteur;

    SELECT tl.LIBELLE AS genre_predominant, COUNT(*) AS frequence
    FROM REDIGER r
    JOIN LIVRE l       ON r.LIVRE_ID = l.LIVRE_ID
    JOIN TYPE_LIVRE tl ON l.ID_TYPE = tl.ID_TYPE
    WHERE r.ID_AUTEUR = p_id_auteur
    GROUP BY tl.LIBELLE
    ORDER BY frequence DESC
    LIMIT 1;
END$$

DELIMITER ;

-- --------------------------------------------------------

--
-- Structure de la table `auteur`
--

DROP TABLE IF EXISTS `auteur`;
CREATE TABLE IF NOT EXISTS `auteur` (
  `ID_AUTEUR` int NOT NULL AUTO_INCREMENT,
  `NOM` varchar(100) NOT NULL,
  `PRENOM` varchar(100) NOT NULL,
  `DATE_NAISSANCE` date DEFAULT NULL,
  `PAYS` varchar(100) DEFAULT NULL,
  PRIMARY KEY (`ID_AUTEUR`),
  KEY `IDX_AUTEUR_NOM` (`NOM`)
) ENGINE=MyISAM AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Déchargement des données de la table `auteur`
--

INSERT INTO `auteur` (`ID_AUTEUR`, `NOM`, `PRENOM`, `DATE_NAISSANCE`, `PAYS`) VALUES
(1, 'Herbert', 'Frank', '1920-10-08', 'USA'),
(2, 'Asimov', 'Isaac', '1920-01-02', 'USA'),
(3, 'Hugo', 'Victor', '1802-02-26', 'France');

-- --------------------------------------------------------

--
-- Structure de la table `edition`
--

DROP TABLE IF EXISTS `edition`;
CREATE TABLE IF NOT EXISTS `edition` (
  `ID_EDITION` int NOT NULL AUTO_INCREMENT,
  `NOM_EDITEUR` varchar(150) NOT NULL,
  `ANNEE_EDITION` int DEFAULT NULL,
  PRIMARY KEY (`ID_EDITION`)
) ENGINE=MyISAM AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Déchargement des données de la table `edition`
--

INSERT INTO `edition` (`ID_EDITION`, `NOM_EDITEUR`, `ANNEE_EDITION`) VALUES
(1, 'Gallimard', 2010),
(2, 'Hachette', 2015),
(3, 'Le Livre de Poche', 2018);

-- --------------------------------------------------------

--
-- Structure de la table `emprunt`
--

DROP TABLE IF EXISTS `emprunt`;
CREATE TABLE IF NOT EXISTS `emprunt` (
  `ID_EMPRUNT` int NOT NULL AUTO_INCREMENT,
  `REFERENCE` varchar(20) NOT NULL,
  `ID_INSCRIT` int NOT NULL,
  `DATE_EMPRUNT` date NOT NULL,
  `DELAI` int NOT NULL DEFAULT '14' COMMENT 'Délai en jours, max 30',
  `DATE_RETOUR` date DEFAULT NULL COMMENT 'NULL = pas encore rendu',
  PRIMARY KEY (`ID_EMPRUNT`),
  KEY `FK_EMPRUNT_EXEMPLAIRE` (`REFERENCE`),
  KEY `FK_EMPRUNT_INSCRIT` (`ID_INSCRIT`),
  KEY `IDX_EMPRUNT_RETOUR` (`DATE_RETOUR`)
) ;

--
-- Déchargement des données de la table `emprunt`
--

INSERT INTO `emprunt` (`ID_EMPRUNT`, `REFERENCE`, `ID_INSCRIT`, `DATE_EMPRUNT`, `DELAI`, `DATE_RETOUR`) VALUES
(1, 'EX001A', 1, '2026-03-14', 14, '2026-03-14');

--
-- Déclencheurs `emprunt`
--
DROP TRIGGER IF EXISTS `tg_score_fidelite`;
DELIMITER $$
CREATE TRIGGER `tg_score_fidelite` BEFORE UPDATE ON `emprunt` FOR EACH ROW BEGIN
    IF NEW.DATE_RETOUR IS NOT NULL AND OLD.DATE_RETOUR IS NULL THEN
        IF NEW.DATE_RETOUR <= DATE_ADD(OLD.DATE_EMPRUNT, INTERVAL OLD.DELAI DAY) THEN
            UPDATE INSCRIT SET SCORE_FIDELITE = SCORE_FIDELITE + 1 WHERE ID_INSCRIT = OLD.ID_INSCRIT;
        ELSE
            UPDATE INSCRIT SET SCORE_FIDELITE = SCORE_FIDELITE - 2 WHERE ID_INSCRIT = OLD.ID_INSCRIT;
        END IF;
    END IF;
END
$$
DELIMITER ;
DROP TRIGGER IF EXISTS `tg_verif_dispo`;
DELIMITER $$
CREATE TRIGGER `tg_verif_dispo` BEFORE INSERT ON `emprunt` FOR EACH ROW BEGIN
    IF EXISTS (
        SELECT 1 FROM EMPRUNT
        WHERE REFERENCE = NEW.REFERENCE
          AND DATE_RETOUR IS NULL
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Erreur : cet exemplaire est déjà emprunté et non rendu.';
    END IF;
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Structure de la table `emprunt_tome`
--

DROP TABLE IF EXISTS `emprunt_tome`;
CREATE TABLE IF NOT EXISTS `emprunt_tome` (
  `ID_EMPRUNT` int NOT NULL AUTO_INCREMENT,
  `TOME_ID` int NOT NULL,
  `ID_INSCRIT` int NOT NULL,
  `DATE_EMPRUNT` date NOT NULL,
  `DELAI` int NOT NULL DEFAULT '14',
  `DATE_RETOUR` date DEFAULT NULL,
  PRIMARY KEY (`ID_EMPRUNT`),
  KEY `FK_ET_TOME` (`TOME_ID`),
  KEY `FK_ET_INSCRIT` (`ID_INSCRIT`)
) ENGINE=MyISAM DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- --------------------------------------------------------

--
-- Structure de la table `exemplaire`
--

DROP TABLE IF EXISTS `exemplaire`;
CREATE TABLE IF NOT EXISTS `exemplaire` (
  `REFERENCE` varchar(20) NOT NULL,
  `LIVRE_ID` int NOT NULL,
  `ID_EDITION` int NOT NULL,
  PRIMARY KEY (`REFERENCE`),
  KEY `FK_EXEMPLAIRE_LIVRE` (`LIVRE_ID`),
  KEY `FK_EXEMPLAIRE_EDITION` (`ID_EDITION`)
) ENGINE=MyISAM DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Déchargement des données de la table `exemplaire`
--

INSERT INTO `exemplaire` (`REFERENCE`, `LIVRE_ID`, `ID_EDITION`) VALUES
('EX001A', 1, 1),
('EX001B', 1, 1),
('EX002A', 2, 2),
('EX002B', 2, 2),
('EX003A', 3, 3),
('EX004A', 4, 1),
('EX004B', 4, 3),
('EX005A', 5, 2);

-- --------------------------------------------------------

--
-- Structure de la table `inscrit`
--

DROP TABLE IF EXISTS `inscrit`;
CREATE TABLE IF NOT EXISTS `inscrit` (
  `ID_INSCRIT` int NOT NULL AUTO_INCREMENT,
  `NOM` varchar(100) NOT NULL,
  `PRENOM` varchar(100) NOT NULL,
  `ADRESSE` varchar(255) DEFAULT NULL,
  `TEL` varchar(20) DEFAULT NULL,
  `EMAIL` varchar(100) NOT NULL,
  `PASSWORD_HASH` varchar(255) NOT NULL COMMENT 'Mot de passe hashé avec bcrypt',
  `ROLE` enum('user','admin') NOT NULL DEFAULT 'user',
  `SCORE_FIDELITE` int NOT NULL DEFAULT '0',
  `DATE_INSCRIPTION` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`ID_INSCRIT`),
  UNIQUE KEY `UQ_INSCRIT_EMAIL` (`EMAIL`),
  KEY `IDX_INSCRIT_NOM` (`NOM`)
) ;

--
-- Déchargement des données de la table `inscrit`
--

INSERT INTO `inscrit` (`ID_INSCRIT`, `NOM`, `PRENOM`, `ADRESSE`, `TEL`, `EMAIL`, `PASSWORD_HASH`, `ROLE`, `SCORE_FIDELITE`, `DATE_INSCRIPTION`) VALUES
(1, 'Admin', 'Super', NULL, NULL, 'admin@biblio.com', '$2b$10$9UsVNHvJ0J7bKAgaSGiK9.H5mihUpra13Qf807h9Iqwhm8CsGpRI6', 'admin', 1, '2026-03-13 22:13:04'),
(2, 'Dupont', 'Alice', NULL, NULL, 'alice@biblio.com', '$2b$10$9UsVNHvJ0J7bKAgaSGiK9.H5mihUpra13Qf807h9Iqwhm8CsGpRI6', 'user', 0, '2026-03-13 22:13:04'),
(3, 'Koné', 'Fatou', NULL, NULL, 'fatou@biblio.com', '$2b$10$9UsVNHvJ0J7bKAgaSGiK9.H5mihUpra13Qf807h9Iqwhm8CsGpRI6', 'user', 0, '2026-03-13 22:13:04'),
(4, 'yannick', 'paterne', NULL, NULL, 'yannick@gmail.com', '$2b$10$/06OwW/5aRAcSyZefJN3YOLqKR.GvW0W2HNLlj84YRRyMCzZVopvm', 'user', 0, '2026-03-14 22:42:54');

-- --------------------------------------------------------

--
-- Structure de la table `livre`
--

DROP TABLE IF EXISTS `livre`;
CREATE TABLE IF NOT EXISTS `livre` (
  `LIVRE_ID` int NOT NULL AUTO_INCREMENT,
  `ID_TYPE` int NOT NULL,
  `TITRE` varchar(200) NOT NULL,
  `ANNEE` int DEFAULT NULL,
  `RESUME` text,
  `IMAGE_URL` varchar(500) DEFAULT 'https://placehold.co/200x300?text=Livre',
  PRIMARY KEY (`LIVRE_ID`),
  KEY `FK_LIVRE_TYPE` (`ID_TYPE`),
  KEY `IDX_LIVRE_TITRE` (`TITRE`)
) ENGINE=MyISAM AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Déchargement des données de la table `livre`
--

INSERT INTO `livre` (`LIVRE_ID`, `ID_TYPE`, `TITRE`, `ANNEE`, `RESUME`, `IMAGE_URL`) VALUES
(1, 2, 'Dune', 1965, 'Saga galactique sur la planète Arrakis.', 'https://covers.openlibrary.org/b/id/8394658-L.jpg'),
(2, 2, 'Fondation', 1951, 'La chute d\'un empire galactique.', 'https://covers.openlibrary.org/b/id/8571281-L.jpg'),
(3, 2, 'Les Robots', 1950, 'Les trois lois de la robotique.', 'https://covers.openlibrary.org/b/id/8228604-L.jpg'),
(4, 1, 'Les Misérables', 1862, 'Jean Valjean et la misère sociale.', 'https://covers.openlibrary.org/b/id/8739161-L.jpg'),
(5, 1, 'Notre-Dame de Paris', 1831, 'Quasimodo et Esmeralda.', 'https://covers.openlibrary.org/b/id/8096216-L.jpg');

-- --------------------------------------------------------

--
-- Structure de la table `manga`
--

DROP TABLE IF EXISTS `manga`;
CREATE TABLE IF NOT EXISTS `manga` (
  `MANGA_ID` int NOT NULL AUTO_INCREMENT,
  `TITRE` varchar(200) NOT NULL,
  `AUTEUR` varchar(200) NOT NULL,
  `GENRE` varchar(100) DEFAULT NULL,
  `DESCRIPTION` text,
  `IMAGE_URL` varchar(500) DEFAULT 'https://placehold.co/200x300?text=Manga',
  PRIMARY KEY (`MANGA_ID`)
) ENGINE=MyISAM AUTO_INCREMENT=9 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Déchargement des données de la table `manga`
--

INSERT INTO `manga` (`MANGA_ID`, `TITRE`, `AUTEUR`, `GENRE`, `DESCRIPTION`, `IMAGE_URL`) VALUES
(1, 'Naruto', 'Masashi Kishimoto', 'Shonen', 'L\'histoire de Naruto Uzumaki, un jeune ninja.', 'https://cdn.myanimelist.net/images/manga/3/258224l.jpg'),
(2, 'One Piece', 'Eiichiro Oda', 'Shonen', 'Monkey D. Luffy et sa quête du One Piece.', 'https://cdn.myanimelist.net/images/manga/2/253146l.jpg'),
(3, 'Attack on Titan', 'Hajime Isayama', 'Seinen', 'L\'humanité contre les titans.', 'https://cdn.myanimelist.net/images/manga/2/37846l.jpg'),
(5, 'GTO', 'Toru Fujisawa', 'Shonen', 'Ah Ah Ah', 'http://localhost:3000/uploads/1773598609588-490793720.webp'),
(6, 'One Punch Man', 'Yusuke Murata', 'KUROKAWA', 'L\'homme le plus fort au monde nomme SAITAMA', 'http://localhost:3000/uploads/1773599267038-980278486.webp'),
(7, 'Slam Dunk', 'Takehiko Inoue', 'Kana', 'Basket de lycee', 'http://localhost:3000/uploads/1773599403553-739535359.webp'),
(8, 'Tokyo Ghoul', 'Sui Ishida', 'Shonen', 'Kaneki Ken', 'http://localhost:3000/uploads/1773599485789-871828269.jpg');

-- --------------------------------------------------------

--
-- Structure de la table `rediger`
--

DROP TABLE IF EXISTS `rediger`;
CREATE TABLE IF NOT EXISTS `rediger` (
  `ID_AUTEUR` int NOT NULL,
  `LIVRE_ID` int NOT NULL,
  PRIMARY KEY (`ID_AUTEUR`,`LIVRE_ID`),
  KEY `FK_REDIGER_LIVRE` (`LIVRE_ID`)
) ENGINE=MyISAM DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Déchargement des données de la table `rediger`
--

INSERT INTO `rediger` (`ID_AUTEUR`, `LIVRE_ID`) VALUES
(1, 1),
(2, 2),
(2, 3),
(3, 4),
(3, 5);

-- --------------------------------------------------------

--
-- Structure de la table `tome`
--

DROP TABLE IF EXISTS `tome`;
CREATE TABLE IF NOT EXISTS `tome` (
  `TOME_ID` int NOT NULL AUTO_INCREMENT,
  `MANGA_ID` int NOT NULL,
  `NUMERO` int NOT NULL,
  `TITRE` varchar(200) DEFAULT NULL,
  `IMAGE_URL` varchar(500) DEFAULT NULL,
  PRIMARY KEY (`TOME_ID`),
  KEY `FK_TOME_MANGA` (`MANGA_ID`)
) ENGINE=MyISAM AUTO_INCREMENT=11 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Déchargement des données de la table `tome`
--

INSERT INTO `tome` (`TOME_ID`, `MANGA_ID`, `NUMERO`, `TITRE`, `IMAGE_URL`) VALUES
(1, 1, 1, 'Naruto — Tome 1', NULL),
(2, 1, 2, 'Naruto — Tome 2', NULL),
(3, 1, 3, 'Naruto — Tome 3', NULL),
(4, 2, 1, 'One Piece — Tome 1', NULL),
(5, 2, 2, 'One Piece — Tome 2', NULL),
(6, 3, 1, 'Attack on Titan — Tome 1', NULL),
(7, 5, 1, 'Great teacher', NULL),
(8, 6, 1, 'Saitama', NULL),
(9, 8, 1, 'Kaneki', NULL),
(10, 7, 1, 'Basket', NULL);

-- --------------------------------------------------------

--
-- Structure de la table `type_livre`
--

DROP TABLE IF EXISTS `type_livre`;
CREATE TABLE IF NOT EXISTS `type_livre` (
  `ID_TYPE` int NOT NULL AUTO_INCREMENT,
  `LIBELLE` varchar(50) NOT NULL,
  PRIMARY KEY (`ID_TYPE`)
) ENGINE=MyISAM AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Déchargement des données de la table `type_livre`
--

INSERT INTO `type_livre` (`ID_TYPE`, `LIBELLE`) VALUES
(1, 'Roman'),
(2, 'Science Fiction'),
(3, 'Poésie'),
(4, 'Policier'),
(5, 'Biographie');
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
