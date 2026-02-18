const express = require('express');
const router = express.Router();
const reportController = require('../controllers/reportController');

// Rutas individuales para cada estadística
router.get('/report/forum-participation', reportController.getForumParticipation);
router.get('/report/top-users', reportController.getTopActiveUsers);
router.get('/report/profile-visits', reportController.getProfileVisits);
router.get('/report/top-stores', reportController.getTopStores);
router.get('/report/bottom-stores', reportController.getBottomStores);
router.get('/report/new-users', reportController.getNewUsersByWeek);
router.get('/report/top-topics', reportController.getTopLikedTopics);

// Ruta combinada con todos los datos del informe
router.get('/report/all', reportController.getAllReportData);

module.exports = router;
