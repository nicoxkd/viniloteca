const db = require('../config/db');

// 1. OBTENER LISTA DE TIENDAS
exports.getStores = (req, res) => {
    const sql = `
        SELECT 
            T.id_tienda AS id, 
            T.nombre AS title, 
            COALESCE(AVG(R.valoracion), 0) AS rating, 
            'vinilos, música, tienda' AS tags, 
            T.ruta_foto AS imagePath, 
            T.descripcion AS description,
            T.localizacion AS location 
        FROM TIENDA T
        LEFT JOIN RESENAS R ON T.id_tienda = R.id_tienda
        GROUP BY T.id_tienda
    `;

    db.query(sql, (err, results) => {
        if (err) return res.json({ success: false, message: err.message });
        
        const data = results.map(item => ({
            ...item,
            rating: parseFloat(item.rating),
            imagePath: item.imagePath 
                ? (item.imagePath.startsWith('http') ? item.imagePath : `${req.protocol}://${req.get('host')}${item.imagePath}`)
                : `${req.protocol}://${req.get('host')}/uploads/logo.png`
        }));

        res.json({ success: true, data });
    });
};

// 2. OBTENER RESEÑAS
exports.getReviews = (req, res) => {
    const idTienda = req.query.id_tienda; 
    const sql = `
        SELECT 
            R.*, 
            U.nombre as nombre_usuario, 
            U.token_usuario,
            U.ruta_foto as foto_usuario
        FROM RESENAS R
        JOIN USUARIO U ON R.id_usuario = U.id_usuario
        WHERE R.id_tienda = ?
        ORDER BY R.likes DESC
    `;

    db.query(sql, [idTienda], (err, result) => {
        if (err) {
            console.log("Error: " + err);
            return res.status(500).json({ success: false, message: 'Error en servidor' });
        }
        
        const processedData = result.map(review => ({
            ...review,
            foto_usuario: review.foto_usuario 
                ? (review.foto_usuario.startsWith('http') ? review.foto_usuario : `${req.protocol}://${req.get('host')}${review.foto_usuario}`)
                : null
        }));

        res.json({ success: true, data: processedData });
    });
};

// 3. GUARDAR RESEÑA
exports.addReview = (req, res) => {
    const { id_tienda, id_usuario, text, rating } = req.body;
    console.log("Guardando reseña:", req.body); 
    const sql = "INSERT INTO RESENAS (id_tienda, id_usuario, texto, valoracion, likes, dislikes) VALUES (?, ?, ?, ?, 0, 0)";

    db.query(sql, [id_tienda, id_usuario, text, rating], (err, result) => {
        if (err) {
            console.log("Error SQL:", err);
            return res.status(500).json({ success: false, message: 'Error al guardar en BD' });
        }

        // --- ¡NUEVO! SUMAR APORTACIÓN AL USUARIO ---
        db.query("UPDATE USUARIO SET aportaciones = aportaciones + 1 WHERE id_usuario = ?", [id_usuario]);
        // -------------------------------------------

        res.json({ success: true, message: 'Reseña guardada correctamente' });
    });
};