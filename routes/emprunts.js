const express = require('express');
const router = express.Router();
const db = require('../db');
const jwt = require('jsonwebtoken');

// Middleware auth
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

// GET mes emprunts en cours
router.get('/mes-emprunts', auth, async (req, res) => {
  try {
    const [rows] = await db.query(`
      SELECT e.ID_EMPRUNT, l.TITRE, e.DATE_EMPRUNT, e.DELAI
      FROM EMPRUNT e
      JOIN EXEMPLAIRE ex ON e.REFERENCE = ex.REFERENCE
      JOIN LIVRE l ON ex.LIVRE_ID = l.LIVRE_ID
      WHERE e.ID_INSCRIT = ? AND e.DATE_RETOUR IS NULL
      ORDER BY e.DATE_EMPRUNT DESC
    `, [req.user.id]);
    res.json(rows);
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

// PUT rendre un livre
router.put('/rendre/:id', auth, async (req, res) => {
  try {
    await db.query(
      'UPDATE EMPRUNT SET DATE_RETOUR = CURDATE() WHERE ID_EMPRUNT = ? AND ID_INSCRIT = ?',
      [req.params.id, req.user.id]
    );
    res.json({ message: 'Livre rendu avec succès' });
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

// POST emprunter un livre
router.post('/emprunter', auth, async (req, res) => {
  try {
    const { livre_id } = req.body;

    // Trouver un exemplaire disponible
    const [exemplaires] = await db.query(`
      SELECT ex.REFERENCE FROM EXEMPLAIRE ex
      WHERE ex.LIVRE_ID = ?
      AND ex.REFERENCE NOT IN (
        SELECT REFERENCE FROM EMPRUNT WHERE DATE_RETOUR IS NULL
      )
      LIMIT 1
    `, [livre_id]);

    if (exemplaires.length === 0) {
      return res.status(400).json({ message: 'Aucun exemplaire disponible' });
    }

    // Vérifier que l'user n'a pas déjà ce livre
    const [dejaEmprunte] = await db.query(`
      SELECT e.ID_EMPRUNT FROM EMPRUNT e
      JOIN EXEMPLAIRE ex ON e.REFERENCE = ex.REFERENCE
      WHERE ex.LIVRE_ID = ? AND e.ID_INSCRIT = ? AND e.DATE_RETOUR IS NULL
    `, [livre_id, req.user.id]);

    if (dejaEmprunte.length > 0) {
      return res.status(400).json({ message: 'Vous avez déjà emprunté ce livre' });
    }

    // Créer l'emprunt
    await db.query(`
      INSERT INTO EMPRUNT (REFERENCE, ID_INSCRIT, DATE_EMPRUNT, DELAI)
      VALUES (?, ?, CURDATE(), 14)
    `, [exemplaires[0].REFERENCE, req.user.id]);

    res.status(201).json({ message: 'Livre emprunté avec succès !' });

  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

// GET mes tomes empruntés
router.get('/mes-tomes', auth, async (req, res) => {
  try {
    const [rows] = await db.query(`
      SELECT et.ID_EMPRUNT, t.TITRE, m.TITRE AS MANGA, et.DATE_EMPRUNT, et.DELAI
      FROM EMPRUNT_TOME et
      JOIN TOME t ON et.TOME_ID = t.TOME_ID
      JOIN MANGA m ON t.MANGA_ID = m.MANGA_ID
      WHERE et.ID_INSCRIT = ? AND et.DATE_RETOUR IS NULL
      ORDER BY et.DATE_EMPRUNT DESC
    `, [req.user.id]);
    res.json(rows);
  } catch (err) {
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

module.exports = router;