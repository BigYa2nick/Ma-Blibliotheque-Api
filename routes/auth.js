const express = require('express');
const router = express.Router();
const bcrypt = require('bcrypt');
const jwt = require('jsonwebtoken');
const db = require('../db');

// =====================
// REGISTER
// =====================
router.post('/register', async (req, res) => {
  try {
    const { nom, prenom, email, password, tel, adresse } = req.body;

    // Vérifier si email déjà utilisé
    const [existing] = await db.query(
      'SELECT ID_INSCRIT FROM INSCRIT WHERE EMAIL = ?', [email]
    );
    if (existing.length > 0) {
      return res.status(400).json({ message: 'Email déjà utilisé' });
    }

    // Hasher le mot de passe
    const hash = await bcrypt.hash(password, 10);

    // Insérer l'utilisateur
    const [result] = await db.query(
      `INSERT INTO INSCRIT (NOM, PRENOM, EMAIL, PASSWORD_HASH, TEL, ADRESSE)
       VALUES (?, ?, ?, ?, ?, ?)`,
      [nom, prenom, email, hash, tel || null, adresse || null]
    );

    res.status(201).json({ message: 'Compte créé avec succès' });

  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

// =====================
// LOGIN
// =====================
router.post('/login', async (req, res) => {
  try {
    const { email, password } = req.body;

    // Chercher l'utilisateur
    const [rows] = await db.query(
      'SELECT * FROM INSCRIT WHERE EMAIL = ?', [email]
    );
    if (rows.length === 0) {
      return res.status(401).json({ message: 'Email ou mot de passe incorrect' });
    }

    const user = rows[0];

    // Vérifier le mot de passe
    const valid = await bcrypt.compare(password, user.PASSWORD_HASH);
    if (!valid) {
      return res.status(401).json({ message: 'Email ou mot de passe incorrect' });
    }

    // Générer le token JWT
    const token = jwt.sign(
      { id: user.ID_INSCRIT, email: user.EMAIL, role: user.ROLE },
      process.env.JWT_SECRET,
      { expiresIn: '24h' }
    );

    res.json({
      token,
      user: {
        id: user.ID_INSCRIT,
        nom: user.NOM,
        prenom: user.PRENOM,
        email: user.EMAIL,
        role: user.ROLE,
        score: user.SCORE_FIDELITE
      }
    });

  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

module.exports = router;