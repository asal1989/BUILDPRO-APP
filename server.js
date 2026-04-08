require('dotenv').config();
const express = require('express');
const { Pool } = require('pg');
const bcrypt = require('bcryptjs');
const cors = require('cors');
const crypto = require('crypto');
const path = require('path');
const multer = require('multer');
const nodemailer = require('nodemailer');

const app = express();
const PORT = process.env.PORT || 3000;

app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// File Upload
const storage = multer.diskStorage({
    destination: './uploads/',
    filename: (req, file, cb) => {
        cb(null, Date.now() + '-' + file.originalname);
    }
});
const upload = multer({ storage });

// Database Connection
const pool = new Pool({
    host: process.env.DB_HOST || 'localhost',
    port: process.env.DB_PORT || 5432,
    database: process.env.DB_NAME || 'buildpro_erp',
    user: process.env.DB_USER || 'postgres',
    password: process.env.DB_PASSWORD || 'postgres'
});

// Email Transporter
const createEmailTransporter = () => {
    return nodemailer.createTransport({
        host: process.env.SMTP_HOST || 'smtp.gmail.com',
        port: process.env.SMTP_PORT || 587,
        secure: false,
        auth: {
            user: process.env.SMTP_USER || '',
            pass: process.env.SMTP_PASS || ''
        }
    });
};

async function sendEmail(to, subject, html) {
    try {
        const transporter = createEmailTransporter();
        await transporter.sendMail({
            from: process.env.SMTP_FROM || '"BuildPro ERP" <noreply@buildpro.com>',
            to,
            subject,
            html
        });
        return { success: true };
    } catch (err) {
        console.error('Email error:', err.message);
        return { success: false, error: err.message };
    }
}

// JWT Secret
const JWT_SECRET = process.env.JWT_SECRET || 'buildpro-secret-key-2024';
// JWT Functions
function generateToken(user) {
    const jwt = require('jsonwebtoken');
    return jwt.sign(
        { id: user.id, user_code: user.user_code, role: user.role, name: user.name },
        JWT_SECRET,
        { expiresIn: '24h' }
    );
}

function verifyToken(token) {
    const jwt = require('jsonwebtoken');
    try {
        return jwt.verify(token, JWT_SECRET);
    } catch {
        return null;
    }
}

// Auth Middleware
function requireAuth(req, res, next) {
    const token = req.headers['authorization']?.replace('Bearer ', '');
    if (!token) return res.status(401).json({ error: 'Authentication required' });
    
    const decoded = verifyToken(token);
    if (!decoded) return res.status(401).json({ error: 'Invalid token' });
    
    req.user = decoded;
    next();
}

// Role Check Middleware
function requireRole(...roles) {
    return (req, res, next) => {
        if (!roles.includes(req.user.role)) {
            return res.status(403).json({ error: 'Access denied' });
        }
        next();
    };
}

// ==================== ROUTES ====================

// Health Check
app.get('/api/health', (req, res) => {
    res.json({ success: true, message: 'BuildPro ERP API running' });
});

// Login
app.post('/api/auth/login', async (req, res) => {
    try {
        const { userCode, password } = req.body;
        
        const result = await pool.query(
            'SELECT * FROM users WHERE user_code = $1 AND is_active = true',
            [userCode]
        );
        
        if (result.rows.length === 0) {
            return res.status(401).json({ error: 'Invalid credentials' });
        }
        
        const user = result.rows[0];
        const validPassword = await bcrypt.compare(password, user.password);
        
        if (!validPassword) {
            return res.status(401).json({ error: 'Invalid credentials' });
        }
        
        const token = generateToken(user);
        
        res.json({
            success: true,
            token,
            user: {
                id: user.id,
                user_code: user.user_code,
                name: user.name,
                email: user.email,
                role: user.role,
                department: user.department
            }
        });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Get Current User
app.get('/api/auth/me', requireAuth, async (req, res) => {
    try {
        const result = await pool.query(
            'SELECT id, user_code, name, email, role, department FROM users WHERE id = $1',
            [req.user.id]
        );
        res.json({ success: true, user: result.rows[0] });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});
// ==================== PROJECTS ====================

// Get All Projects
app.get('/api/projects', requireAuth, async (req, res) => {
    try {
        const result = await pool.query(
            'SELECT * FROM projects ORDER BY created_at DESC'
        );
        res.json({ success: true, data: result.rows });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Create Project
app.post('/api/projects', requireAuth, async (req, res) => {
    try {
        const { project_code, project_name, client_name, location, start_date, end_date, budget, status } = req.body;
        
        const result = await pool.query(
            `INSERT INTO projects (project_code, project_name, client_name, location, start_date, end_date, budget, status)
             VALUES ($1, $2, $3, $4, $5, $6, $7, $8) RETURNING *`,
            [project_code, project_name, client_name, location, start_date, end_date, budget, status || 'Active']
        );
        
        res.json({ success: true, data: result.rows[0] });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// ==================== VENDORS ====================

// Get All Vendors
app.get('/api/vendors', requireAuth, async (req, res) => {
    try {
        const result = await pool.query(
            'SELECT * FROM vendors WHERE is_active = true ORDER BY vendor_name'
        );
        res.json({ success: true, data: result.rows });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Create Vendor
app.post('/api/vendors', requireAuth, async (req, res) => {
    try {
        const { vendor_code, vendor_name, contact_person, phone, email, address, gst_number, pan_number, bank_details } = req.body;
        
        const result = await pool.query(
            `INSERT INTO vendors (vendor_code, vendor_name, contact_person, phone, email, address, gst_number, pan_number, bank_details)
             VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9) RETURNING *`,
            [vendor_code, vendor_name, contact_person, phone, email, address, gst_number, pan_number, bank_details]
        );
        
        res.json({ success: true, data: result.rows[0] });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});
// ==================== PURCHASE ORDERS ====================

// Get All POs
app.get('/api/purchase-orders', requireAuth, async (req, res) => {
    try {
        const { status, project_id, vendor_id } = req.query;
        let query = `
            SELECT po.*, p.project_name, v.vendor_name
            FROM purchase_orders po
            LEFT JOIN projects p ON po.project_id = p.id
            LEFT JOIN vendors v ON po.vendor_id = v.id
            WHERE 1=1
        `;
        
        const params = [];
        let idx = 1;
        
        if (status) { query += ` AND po.status = $${idx++}`; params.push(status); }
        if (project_id) { query += ` AND po.project_id = $${idx++}`; params.push(project_id); }
        if (vendor_id) { query += ` AND po.vendor_id = $${idx++}`; params.push(vendor_id); }
        
        query += ' ORDER BY po.created_at DESC';
        
        const result = await pool.query(query, params);
        
        // Get items for each PO
        for (let po of result.rows) {
            const items = await pool.query('SELECT * FROM po_items WHERE po_id = $1', [po.id]);
            po.items = items.rows;
        }
        
        res.json({ success: true, data: result.rows });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Create PO
app.post('/api/purchase-orders', requireAuth, async (req, res) => {
    try {
        const { po_number, project_id, vendor_id, po_date, delivery_date, items } = req.body;
        
        let total_amount = 0;
        if (items) {
            total_amount = items.reduce((sum, item) => sum + (item.amount || 0), 0);
        }
        
        const result = await pool.query(
            `INSERT INTO purchase_orders (po_number, project_id, vendor_id, po_date, delivery_date, total_amount, created_by)
             VALUES ($1, $2, $3, $4, $5, $6, $7) RETURNING *`,
            [po_number, project_id, vendor_id, po_date, delivery_date, total_amount, req.user.id]
        );
        
        const po = result.rows[0];
        
        // Add items
        if (items && items.length > 0) {
            for (let item of items) {
                await pool.query(
                    `INSERT INTO po_items (po_id, item_description, unit, quantity, rate, amount)
                     VALUES ($1, $2, $3, $4, $5, $6)`,
                    [po.id, item.item_description, item.unit, item.quantity, item.rate, item.amount]
                );
            }
        }
        
        res.json({ success: true, data: po });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});
// ==================== BILLS ====================

// Get All Bills
app.get('/api/bills', requireAuth, async (req, res) => {
    try {
        const { status, project_id, vendor_id, payment_status } = req.query;
        let query = `
            SELECT b.*, p.project_name, v.vendor_name
            FROM bills b
            LEFT JOIN projects p ON b.project_id = p.id
            LEFT JOIN vendors v ON b.vendor_id = v.id
            WHERE 1=1
        `;
        
        const params = [];
        let idx = 1;
        
        if (status) { query += ` AND b.status = $${idx++}`; params.push(status); }
        if (project_id) { query += ` AND b.project_id = $${idx++}`; params.push(project_id); }
        if (vendor_id) { query += ` AND b.vendor_id = $${idx++}`; params.push(vendor_id); }
        if (payment_status) { query += ` AND b.payment_status = $${idx++}`; params.push(payment_status); }
        
        query += ' ORDER BY b.created_at DESC';
        
        const result = await pool.query(query, params);
        res.json({ success: true, data: result.rows });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Create Bill
app.post('/api/bills', requireAuth, async (req, res) => {
    try {
        const { bill_number, project_id, vendor_id, bill_date, bill_amount, tax_amount, total_amount, submitted_by, received_date, remarks } = req.body;
        
        const result = await pool.query(
            `INSERT INTO bills (bill_number, project_id, vendor_id, bill_date, bill_amount, tax_amount, total_amount, submitted_by, received_date, remarks, created_by)
             VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11) RETURNING *`,
            [bill_number, project_id, vendor_id, bill_date, bill_amount, tax_amount || 0, total_amount, submitted_by, received_date, remarks, req.user.id]
        );
        
        res.json({ success: true, data: result.rows[0] });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Update Bill Status
app.patch('/api/bills/:id/status', requireAuth, async (req, res) => {
    try {
        const { status } = req.body;
        
        const result = await pool.query(
            `UPDATE bills SET status = $1, approved_by = $2, approved_date = CURRENT_TIMESTAMP
             WHERE id = $3 RETURNING *`,
            [status, req.user.id, req.params.id]
        );
        
        res.json({ success: true, data: result.rows[0] });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});
// ==================== STATIC FILES ====================

// Serve uploaded files
app.use('/uploads', express.static(path.join(__dirname, 'uploads')));

// Serve public HTML files
app.use(express.static(path.join(__dirname, 'public')));

// Main index
app.get('/', (req, res) => {
    res.sendFile(path.join(__dirname, 'public', 'index.html'));
});

// Login page
app.get('/login', (req, res) => {
    res.sendFile(path.join(__dirname, 'public', 'login.html'));
});

// Catch-all for HTML pages
app.get('/:page', (req, res) => {
    const page = req.params.page;
    const allowedPages = ['index', 'login', 'dashboard', 'material-indent', 'purchase-orders', 
        'vendors', 'bills', 'grn', 'quotations', 'reports-analytics', 'settings',
        'approval-workflow', 'delivery-grn', 'invoice-payment', 'bill-tracker'];
    
    if (allowedPages.includes(page)) {
        res.sendFile(path.join(__dirname, 'public', page + '.html'));
    } else {
        res.status(404).send('Page not found');
    }
});

// ==================== START SERVER ====================

app.listen(PORT, '0.0.0.0', () => {
    console.log('='.repeat(50));
    console.log('🏗️  BuildPro ERP Server Running');
    console.log(`📍 Port: ${PORT}`);
    console.log(`🌐 URL: http://localhost:${PORT}`);
    console.log('='.repeat(50));
});

module.exports = app;
