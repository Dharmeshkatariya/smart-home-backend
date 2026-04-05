const express = require('express');
const router = express.Router();
const {
    register,
    login,
    logout,
    refreshToken,
    getMe,
    validateToken
} = require('../controllers/authController');
const { protect } = require('../middleware/authMiddleware');
const { registerValidation, loginValidation } = require('../middleware/validationMiddleware');

// Public routes
router.post('/register', registerValidation, register);
router.post('/login', loginValidation, login);
router.post('/refresh-token', refreshToken);

// Protected routes
router.post('/logout', protect, logout);
router.get('/me', protect, getMe);
router.get('/validate', protect, validateToken);

module.exports = router;