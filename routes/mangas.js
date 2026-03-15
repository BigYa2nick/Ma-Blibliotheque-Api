const express = require('express');
const router = express.Router();
const db = require('../db');
const jwt = require('jsonwebtoken');

function auth(req, res, next) {
  const token = req.headers.authorization?.split(' ')[1];
  if (!token) return res.status(401).json({ message: 'Non autorisé' });
  try {
    req.user = jwt.verify(token, process.env.JWT_SECRET);
    next();
  } catch {
    res.status(401).json({ message: 'Token invalide' });
  }
}

function adminOnly(req, res, next) {
  if (req.user.role !== 'admin') return res.status(403).json({ message: 'Accès refusé' });
  next();
}

// GET tous les mangas
router.get('/', async (req, res) => {
  try {
    const [rows] = await db.query(`
      SELECT m.*, COUNT(t.TOME_ID) AS NB_TOMES
      FROM MANGA m
      LEFT JOIN TOME t ON m.MANGA_ID = t.MANGA_ID
      GROUP BY m.MANGA_ID
      ORDER BY m.TITRE
    `);
    res.json(rows);
  } catch (err) {
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

// GET tomes d'un manga
router.get('/:id/tomes', auth, async (req, res) => {
  try {
    const [tomes] = await db.query(`
      SELECT t.*,
        CASE WHEN e.ID_EMPRUNT IS NOT NULL THEN 1 ELSE 0 END AS EMPRUNTE,
        CASE WHEN e.ID_INSCRIT = ? THEN 1 ELSE 0 END AS MON_EMPRUNT,
        e.ID_EMPRUNT
      FROM TOME t
      LEFT JOIN EMPRUNT_TOME e ON t.TOME_ID = e.TOME_ID AND e.DATE_RETOUR IS NULL
      WHERE t.MANGA_ID = ?
      ORDER BY t.NUMERO
    `, [req.user.id, req.params.id]);
    res.json(tomes);
  } catch (err) {
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

// POST emprunter un tome
router.post('/emprunter', auth, async (req, res) => {
  try {
    const { tome_id } = req.body;

    const [dispo] = await db.query(
      'SELECT * FROM EMPRUNT_TOME WHERE TOME_ID = ? AND DATE_RETOUR IS NULL',
      [tome_id]
    );
    if (dispo.length > 0) {
      return res.status(400).json({ message: 'Ce tome est déjà emprunté' });
    }

    await db.query(
      'INSERT INTO EMPRUNT_TOME (TOME_ID, ID_INSCRIT, DATE_EMPRUNT, DELAI) VALUES (?, ?, CURDATE(), 14)',
      [tome_id, req.user.id]
    );
    res.status(201).json({ message: 'Tome emprunté !' });
  } catch (err) {
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

// PUT rendre un tome
router.put('/rendre/:id', auth, async (req, res) => {
  try {
    await db.query(
      'UPDATE EMPRUNT_TOME SET DATE_RETOUR = CURDATE() WHERE ID_EMPRUNT = ? AND ID_INSCRIT = ?',
      [req.params.id, req.user.id]
    );
    res.json({ message: 'Tome rendu !' });
  } catch (err) {
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

// POST ajouter un manga (admin)
router.post('/', auth, adminOnly, async (req, res) => {
  try {
    const { titre, auteur, genre, description, image_url } = req.body;
    await db.query(
      'INSERT INTO MANGA (TITRE, AUTEUR, GENRE, DESCRIPTION, IMAGE_URL) VALUES (?, ?, ?, ?, ?)',
      [titre, auteur, genre, description, image_url || 'https://placehold.co/200x300?text=Manga']
    );
    res.status(201).json({ message: 'Manga ajouté !' });
  } catch (err) {
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

// POST ajouter un tome (admin)
router.post('/:id/tomes', auth, adminOnly, async (req, res) => {
  try {
    const { numero, titre } = req.body;
    await db.query(
      'INSERT INTO TOME (MANGA_ID, NUMERO, TITRE) VALUES (?, ?, ?)',
      [req.params.id, numero, titre]
    );
    res.status(201).json({ message: 'Tome ajouté !' });
  } catch (err) {
    res.status(500).json({ message: 'Erreur serveur' });
  }
});
// DELETE supprimer un manga
router.delete('/:id', auth, adminOnly, async (req, res) => {
  try {
    await db.query('DELETE FROM TOME WHERE MANGA_ID = ?', [req.params.id]);
    await db.query('DELETE FROM MANGA WHERE MANGA_ID = ?', [req.params.id]);
    res.json({ message: 'Manga supprimé !' });
  } catch (err) {
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

// PUT modifier un manga
router.put('/:id', auth, adminOnly, async (req, res) => {
  try {
    const { titre, auteur, genre, description, image_url } = req.body;
    await db.query(
      'UPDATE MANGA SET TITRE=?, AUTEUR=?, GENRE=?, DESCRIPTION=?, IMAGE_URL=? WHERE MANGA_ID=?',
      [titre, auteur, genre, description, image_url, req.params.id]
    );
    res.json({ message: 'Manga modifié !' });
  } catch (err) {
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

module.exports = router;