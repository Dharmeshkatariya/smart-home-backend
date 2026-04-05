const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
require('dotenv').config();

const User = require('../models/User');

const seedUsers = async () => {
    try {
        await mongoose.connect(process.env.MONGODB_URI);

        // Clear existing users
        await User.deleteMany({});

        // Create admin user
        const adminPassword = await bcrypt.hash('admin123', 10);
        const admin = await User.create({
            username: 'admin',
            email: 'admin@example.com',
            password: adminPassword,
            fullName: 'System Administrator',
            role: 'admin',
            isActive: true
        });

        // Create regular user
        const userPassword = await bcrypt.hash('user123', 10);
        const user = await User.create({
            username: 'john_doe',
            email: 'john@example.com',
            password: userPassword,
            fullName: 'John Doe',
            role: 'user',
            isActive: true
        });

        console.log('✅ Seed data created successfully');
        console.log('Admin credentials:');
        console.log('  Username: admin');
        console.log('  Password: admin123');
        console.log('\nUser credentials:');
        console.log('  Username: john_doe');
        console.log('  Password: user123');

        process.exit(0);
    } catch (error) {
        console.error('❌ Seed error:', error);
        process.exit(1);
    }
};

seedUsers();