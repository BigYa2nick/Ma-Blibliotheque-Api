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

// GET tous les livres avec auteur et type
router.get('/', async (req, res) => {
  try {
    const [rows] = await db.query(`
      SELECT 
        l.LIVRE_ID, l.TITRE, l.ANNEE, l.RESUME, l.IMAGE_URL,
        t.LIBELLE AS TYPE,
        CONCAT(a.PRENOM, ' ', a.NOM) AS AUTEUR
      FROM LIVRE l
      JOIN TYPE_LIVRE t ON l.ID_TYPE = t.ID_TYPE
      JOIN REDIGER r ON l.LIVRE_ID = r.LIVRE_ID
      JOIN AUTEUR a ON r.ID_AUTEUR = a.ID_AUTEUR
      ORDER BY l.TITRE
    `);
    res.json(rows);
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

// GET un livre par ID
router.get('/:id', async (req, res) => {
  try {
    const [rows] = await db.query(`
      SELECT 
        l.LIVRE_ID, l.TITRE, l.ANNEE, l.RESUME, l.IMAGE_URL,
        t.LIBELLE AS TYPE,
        CONCAT(a.PRENOM, ' ', a.NOM) AS AUTEUR,
        COUNT(ex.REFERENCE) AS TOTAL_EXEMPLAIRES,
        SUM(CASE WHEN e.DATE_RETOUR IS NULL AND e.ID_EMPRUNT IS NOT NULL THEN 1 ELSE 0 END) AS NB_EMPRUNTES
      FROM LIVRE l
      JOIN TYPE_LIVRE t ON l.ID_TYPE = t.ID_TYPE
      JOIN REDIGER r ON l.LIVRE_ID = r.LIVRE_ID
      JOIN AUTEUR a ON r.ID_AUTEUR = a.ID_AUTEUR
      LEFT JOIN EXEMPLAIRE ex ON l.LIVRE_ID = ex.LIVRE_ID
      LEFT JOIN EMPRUNT e ON ex.REFERENCE = e.REFERENCE
      WHERE l.LIVRE_ID = ?
      GROUP BY l.LIVRE_ID
    `, [req.params.id]);

    if (rows.length === 0) return res.status(404).json({ message: 'Livre non trouvé' });
    res.json(rows[0]);
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

// PUT modifier un livre
router.put('/:id', auth, adminOnly, async (req, res) => {
  try {
    const { titre, annee, resume, image_url } = req.body;
    await db.query(
      'UPDATE LIVRE SET TITRE=?, ANNEE=?, RESUME=?, IMAGE_URL=? WHERE LIVRE_ID=?',
      [titre, annee, resume, image_url, req.params.id]
    );
    res.json({ message: 'Livre modifié !' });
  } catch (err) {
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

module.exports = router;