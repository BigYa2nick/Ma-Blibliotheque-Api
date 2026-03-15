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

// GET tous les utilisateurs
router.get('/', auth, adminOnly, async (req, res) => {
  try {
    const [rows] = await db.query(
      'SELECT ID_INSCRIT, NOM, PRENOM, EMAIL, ROLE, SCORE_FIDELITE, DATE_INSCRIPTION FROM INSCRIT'
    );
    res.json(rows);
  } catch (err) {
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

// PUT changer le rôle
router.put('/role/:id', auth, adminOnly, async (req, res) => {
  try {
    const [rows] = await db.query('SELECT ROLE FROM INSCRIT WHERE ID_INSCRIT = ?', [req.params.id]);
    const newRole = rows[0].ROLE === 'admin' ? 'user' : 'admin';
    await db.query('UPDATE INSCRIT SET ROLE = ? WHERE ID_INSCRIT = ?', [newRole, req.params.id]);
    res.json({ message: 'Rôle mis à jour', role: newRole });
  } catch (err) {
    res.status(500).json({ message: 'Erreur serveur' });
  }
});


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

// POST ajouter un livre
router.post('/', auth, adminOnly, async (req, res) => {
  try {
    const { titre, annee, resume, image_url, id_type, id_auteur } = req.body;
    const [result] = await db.query(
      'INSERT INTO LIVRE (ID_TYPE, TITRE, ANNEE, RESUME, IMAGE_URL) VALUES (?, ?, ?, ?, ?)',
      [id_type, titre, annee, resume, image_url || 'https://placehold.co/200x300?text=Livre']
    );
    await db.query('INSERT INTO REDIGER (ID_AUTEUR, LIVRE_ID) VALUES (?, ?)', [id_auteur, result.insertId]);
    res.status(201).json({ message: 'Livre ajouté' });
  } catch (err) {
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

// DELETE supprimer un livre
router.delete('/:id', auth, adminOnly, async (req, res) => {
  try {
    await db.query('DELETE FROM REDIGER WHERE LIVRE_ID = ?', [req.params.id]);
    await db.query('DELETE FROM LIVRE WHERE LIVRE_ID = ?', [req.params.id]);
    res.json({ message: 'Livre supprimé' });
  } catch (err) {
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

module.exports = router;