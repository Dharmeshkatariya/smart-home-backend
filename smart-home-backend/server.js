const express = require('express');
const cors = require('cors');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const sqlite3 = require('sqlite3').verbose();

const app = express();
app.use(cors());
app.use(express.json());

// Use in-memory database for Render (or file-based)
const db = new sqlite3.Database(':memory:');

// Create users table
db.serialize(() => {
    db.run(`CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT UNIQUE,
        email TEXT UNIQUE,
        password TEXT,
        fullName TEXT,
        role TEXT,
        createdAt DATETIME DEFAULT CURRENT_TIMESTAMP
    )`);

    // Create admin user
    const hashPassword = async (password) => await bcrypt.hash(password, 10);
    hashPassword('admin123').then(hashed => {
        db.run(`INSERT OR IGNORE INTO users (username, email, password, fullName, role)
                VALUES (?, ?, ?, ?, ?)`,
                ['admin', 'admin@smarthome.com', hashed, 'System Administrator', 'admin']);
        console.log('✅ Admin user created');
    });

    // Create demo user
    hashPassword('demo123').then(hashed => {
        db.run(`INSERT OR IGNORE INTO users (username, email, password, fullName, role)
                VALUES (?, ?, ?, ?, ?)`,
                ['demo', 'demo@smarthome.com', hashed, 'Demo User', 'user']);
        console.log('✅ Demo user created');
    });
});

// Health check endpoint
app.get('/api/health', (req, res) => {
    res.json({
        success: true,
        status: 'OK',
        message: 'Smart Home API Running on Render',
        timestamp: new Date().toISOString()
    });
});

// Login endpoint
app.post('/api/auth/login', async (req, res) => {
    const { username, password } = req.body;

    if (!username || !password) {
        return res.status(400).json({
            success: false,
            message: 'Username and password required'
        });
    }

    db.get(`SELECT * FROM users WHERE username = ? OR email = ?`,
        [username, username],
        async (err, user) => {
            if (err || !user) {
                return res.status(401).json({
                    success: false,
                    message: 'Invalid credentials'
                });
            }

            const isValid = await bcrypt.compare(password, user.password);
            if (!isValid) {
                return res.status(401).json({
                    success: false,
                    message: 'Invalid credentials'
                });
            }

            const token = jwt.sign(
                { userId: user.id, username: user.username },
                process.env.JWT_SECRET || 'smart_home_secret_key_2024',
                { expiresIn: '7d' }
            );

            res.json({
                success: true,
                message: 'Login successful',
                data: {
                    user: {
                        id: user.id,
                        username: user.username,
                        email: user.email,
                        fullName: user.fullName,
                        role: user.role
                    },
                    accessToken: token
                }
            });
        });
});

// Register endpoint
app.post('/api/auth/register', async (req, res) => {
    const { username, email, password, fullName } = req.body;

    if (!username || !email || !password || !fullName) {
        return res.status(400).json({
            success: false,
            message: 'All fields are required'
        });
    }

    const hashedPassword = await bcrypt.hash(password, 10);

    db.run(`INSERT INTO users (username, email, password, fullName, role) VALUES (?, ?, ?, ?, ?)`,
        [username.toLowerCase(), email.toLowerCase(), hashedPassword, fullName, 'user'],
        function(err) {
            if (err) {
                return res.status(400).json({
                    success: false,
                    message: 'Username or email already exists'
                });
            }

            const token = jwt.sign(
                { userId: this.lastID, username },
                process.env.JWT_SECRET || 'smart_home_secret_key_2024',
                { expiresIn: '7d' }
            );

            res.status(201).json({
                success: true,
                message: 'User registered successfully',
                data: {
                    user: {
                        id: this.lastID,
                        username,
                        email,
                        fullName,
                        role: 'user'
                    },
                    accessToken: token
                }
            });
        });
});

// Validate token
app.get('/api/auth/validate', (req, res) => {
    const token = req.headers.authorization?.split(' ')[1];
    if (!token) {
        return res.status(401).json({
            success: false,
            message: 'No token provided'
        });
    }

    try {
        const decoded = jwt.verify(token, process.env.JWT_SECRET || 'smart_home_secret_key_2024');
        db.get(`SELECT id, username, email, fullName, role FROM users WHERE id = ?`,
            [decoded.userId],
            (err, user) => {
                if (err || !user) {
                    return res.status(401).json({
                        success: false,
                        message: 'Invalid token'
                    });
                }
                res.json({
                    success: true,
                    message: 'Token is valid',
                    data: { user }
                });
            });
    } catch (error) {
        res.status(401).json({
            success: false,
            message: 'Invalid or expired token'
        });
    }
});

// Get current user
app.get('/api/auth/me', (req, res) => {
    const token = req.headers.authorization?.split(' ')[1];
    if (!token) {
        return res.status(401).json({
            success: false,
            message: 'No token provided'
        });
    }

    try {
        const decoded = jwt.verify(token, process.env.JWT_SECRET || 'smart_home_secret_key_2024');
        db.get(`SELECT id, username, email, fullName, role, createdAt FROM users WHERE id = ?`,
            [decoded.userId],
            (err, user) => {
                if (err || !user) {
                    return res.status(401).json({
                        success: false,
                        message: 'User not found'
                    });
                }
                res.json({
                    success: true,
                    data: { user }
                });
            });
    } catch (error) {
        res.status(401).json({
            success: false,
            message: 'Invalid token'
        });
    }
});

// Logout endpoint
app.post('/api/auth/logout', (req, res) => {
    res.json({
        success: true,
        message: 'Logged out successfully'
    });
});

// Get all users (for testing)
app.get('/api/users', (req, res) => {
    db.all(`SELECT id, username, email, fullName, role, createdAt FROM users`, [], (err, users) => {
        if (err) {
            return res.status(500).json({
                success: false,
                message: 'Error fetching users'
            });
        }
        res.json({
            success: true,
            count: users.length,
            data: { users }
        });
    });
});

// Root endpoint
app.get('/', (req, res) => {
    res.json({
        success: true,
        name: 'Smart Home API',
        version: '1.0.0',
        endpoints: {
            health: '/api/health',
            login: '/api/auth/login',
            register: '/api/auth/register',
            validate: '/api/auth/validate',
            me: '/api/auth/me',
            users: '/api/users'
        }
    });
});

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
    console.log(`\n========================================`);
    console.log(`🚀 Smart Home API Deployed on Render`);
    console.log(`========================================`);
    console.log(`📍 Port: ${PORT}`);
    console.log(`📡 Health: /api/health`);
    console.log(`🔐 Login: /api/auth/login`);
    console.log(`========================================\n`);
});