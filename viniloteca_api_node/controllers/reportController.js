const db = require('../config/db');

// 1. PARTICIPACIONES EN FOROS POR SEMANA (últimas 8 semanas)
exports.getForumParticipation = (req, res) => {
    const sql = `
        SELECT 
            YEARWEEK(fecha, 1) as semana,
            COUNT(*) as participaciones
        FROM (
            SELECT fecha_inicio as fecha FROM TEMA WHERE fecha_inicio >= DATE_SUB(NOW(), INTERVAL 8 WEEK)
            UNION ALL
            SELECT fecha FROM COMENTARIOS WHERE fecha >= DATE_SUB(NOW(), INTERVAL 8 WEEK)
        ) participaciones
        GROUP BY YEARWEEK(fecha, 1)
        ORDER BY semana ASC
    `;
    
    db.query(sql, (err, results) => {
        if (err) return res.json({ success: false, message: err.message });
        res.json({ success: true, data: results });
    });
};

// 2. TOP 3 USUARIOS MÁS ACTIVOS (por aportaciones)
exports.getTopActiveUsers = (req, res) => {
    const sql = `
        SELECT nombre, aportaciones 
        FROM USUARIO 
        ORDER BY aportaciones DESC 
        LIMIT 3
    `;
    
    db.query(sql, (err, results) => {
        if (err) return res.json({ success: false, message: err.message });
        res.json({ success: true, data: results });
    });
};

// 3. PERFILES PULSADOS (último año, agrupado por mes)
exports.getProfileVisits = (req, res) => {
    const sql = `
        SELECT 
            DATE_FORMAT(fecha_visita, '%Y-%m') as mes,
            COUNT(*) as visitas
        FROM VISITAS_PERFIL 
        WHERE fecha_visita >= DATE_SUB(NOW(), INTERVAL 1 YEAR)
        GROUP BY DATE_FORMAT(fecha_visita, '%Y-%m')
        ORDER BY mes ASC
    `;
    
    db.query(sql, (err, results) => {
        if (err) return res.json({ success: false, message: err.message });
        res.json({ success: true, data: results });
    });
};

// 4a. TIENDAS MÁS VISITADAS (Top 3)
exports.getTopStores = (req, res) => {
    const sql = `
        SELECT T.nombre, COUNT(V.id_visita) as visitas
        FROM TIENDA T
        LEFT JOIN VISITAS_TIENDA V ON T.id_tienda = V.id_tienda
        GROUP BY T.id_tienda, T.nombre
        ORDER BY visitas DESC
        LIMIT 3
    `;
    
    db.query(sql, (err, results) => {
        if (err) return res.json({ success: false, message: err.message });
        res.json({ success: true, data: results });
    });
};

// 4b. TIENDAS MENOS VISITADAS (Bottom 3)
exports.getBottomStores = (req, res) => {
    const sql = `
        SELECT T.nombre, COUNT(V.id_visita) as visitas
        FROM TIENDA T
        LEFT JOIN VISITAS_TIENDA V ON T.id_tienda = V.id_tienda
        GROUP BY T.id_tienda, T.nombre
        ORDER BY visitas ASC
        LIMIT 3
    `;
    
    db.query(sql, (err, results) => {
        if (err) return res.json({ success: false, message: err.message });
        res.json({ success: true, data: results });
    });
};

// 5. NUEVOS USUARIOS DEL MES (dividido por semanas)
exports.getNewUsersByWeek = (req, res) => {
    const sql = `
        SELECT 
            WEEK(fecha_union, 1) - WEEK(DATE_FORMAT(NOW(), '%Y-%m-01'), 1) + 1 as semana,
            COUNT(*) as usuarios
        FROM USUARIO 
        WHERE MONTH(fecha_union) = MONTH(NOW()) AND YEAR(fecha_union) = YEAR(NOW())
        GROUP BY WEEK(fecha_union, 1)
        ORDER BY semana ASC
    `;
    
    db.query(sql, (err, results) => {
        if (err) return res.json({ success: false, message: err.message });
        res.json({ success: true, data: results });
    });
};

// 6. TOP 3 TEMAS CON MÁS LIKES
exports.getTopLikedTopics = (req, res) => {
    const sql = `
        SELECT titulo, likes 
        FROM TEMA 
        ORDER BY likes DESC 
        LIMIT 3
    `;
    
    db.query(sql, (err, results) => {
        if (err) return res.json({ success: false, message: err.message });
        res.json({ success: true, data: results });
    });
};

// ENDPOINT COMBINADO: Todos los datos del informe
exports.getAllReportData = (req, res) => {
    const queries = {
        forumParticipation: `
            SELECT 
                YEARWEEK(fecha, 1) as semana,
                COUNT(*) as participaciones
            FROM (
                SELECT fecha_inicio as fecha FROM TEMA WHERE fecha_inicio >= DATE_SUB(NOW(), INTERVAL 8 WEEK)
                UNION ALL
                SELECT fecha FROM COMENTARIOS WHERE fecha >= DATE_SUB(NOW(), INTERVAL 8 WEEK)
            ) participaciones
            GROUP BY YEARWEEK(fecha, 1)
            ORDER BY semana ASC
        `,
        topActiveUsers: `
            SELECT nombre, aportaciones 
            FROM USUARIO 
            ORDER BY aportaciones DESC 
            LIMIT 3
        `,
        profileVisits: `
            SELECT 
                DATE_FORMAT(fecha_visita, '%Y-%m') as mes,
                COUNT(*) as visitas
            FROM VISITAS_PERFIL 
            WHERE fecha_visita >= DATE_SUB(NOW(), INTERVAL 1 YEAR)
            GROUP BY DATE_FORMAT(fecha_visita, '%Y-%m')
            ORDER BY mes ASC
        `,
        topStores: `
            SELECT T.nombre, COUNT(V.id_visita) as visitas
            FROM TIENDA T
            LEFT JOIN VISITAS_TIENDA V ON T.id_tienda = V.id_tienda
            GROUP BY T.id_tienda, T.nombre
            ORDER BY visitas DESC
            LIMIT 3
        `,
        bottomStores: `
            SELECT T.nombre, COUNT(V.id_visita) as visitas
            FROM TIENDA T
            LEFT JOIN VISITAS_TIENDA V ON T.id_tienda = V.id_tienda
            GROUP BY T.id_tienda, T.nombre
            ORDER BY visitas ASC
            LIMIT 3
        `,
        newUsers: `
            SELECT 
                WEEK(fecha_union, 1) - WEEK(DATE_FORMAT(NOW(), '%Y-%m-01'), 1) + 1 as semana,
                COUNT(*) as usuarios
            FROM USUARIO 
            WHERE MONTH(fecha_union) = MONTH(NOW()) AND YEAR(fecha_union) = YEAR(NOW())
            GROUP BY WEEK(fecha_union, 1)
            ORDER BY semana ASC
        `,
        topLikedTopics: `
            SELECT titulo, likes 
            FROM TEMA 
            ORDER BY likes DESC 
            LIMIT 3
        `
    };

    const results = {};
    const keys = Object.keys(queries);
    let completed = 0;
    let hasError = false;

    keys.forEach(key => {
        db.query(queries[key], (err, data) => {
            if (hasError) return;
            
            if (err) {
                hasError = true;
                return res.json({ success: false, message: err.message });
            }
            
            results[key] = data;
            completed++;
            
            if (completed === keys.length) {
                res.json({ success: true, data: results });
            }
        });
    });
};
