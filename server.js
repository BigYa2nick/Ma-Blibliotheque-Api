const express = require('express');
const cors = require('cors');
const path = require('path');
const fs = require('fs');
require('dotenv').config();

const app = express();

// Créer le dossier uploads s'il existe pas
if (!fs.existsSync('uploads')) fs.mkdirSync('uploads');

app.use(cors({ origin: 'http://localhost:4200' }));
app.use(express.json());

// Servir les images uploadées
app.use('/uploads', express.static(path.join(__dirname, 'uploads')));

// Routes
app.use('/api/auth', require('./routes/auth'));
app.use('/api/livres', require('./routes/livres'));
app.use('/api/emprunts', require('./routes/emprunts'));
app.use('/api/users', require('./routes/users'));
app.use('/api/upload', require('./routes/upload'));
app.use('/api/mangas', require('./routes/mangas'));

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
  console.log(`Serveur lancé sur http://localhost:${PORT}`);
});