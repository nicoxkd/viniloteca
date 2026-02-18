const express = require('express');
const cors = require('cors');
const bodyParser = require('body-parser');
const path = require('path');

const app = express();
const port = 3000;

// Middleware
app.use(cors());
app.use(bodyParser.json());
app.use(bodyParser.urlencoded({ extended: true }));

// Configurar carpeta de subidas pública
app.use('/uploads', express.static(path.join(__dirname, 'uploads')));

// --- IMPORTAR RUTAS (MVC) ---
const authRoutes = require('./routes/authRoutes');
const profileRoutes = require('./routes/profileRoutes');
const forumRoutes = require('./routes/forumRoutes');
const shopRoutes = require('./routes/shopRoutes');
const reportRoutes = require('./routes/reportRoutes'); // Rutas del informe PDF

// --- USAR RUTAS ---
app.use('/', authRoutes);
app.use('/', profileRoutes);
app.use('/', forumRoutes);
app.use('/', shopRoutes);
app.use('/', reportRoutes); // Rutas del informe PDF

// Iniciar Servidor
app.listen(port, () => {
    console.log(`🚀 Servidor MVC corriendo en http://localhost:${port}`);
});