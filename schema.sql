-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Users Table
CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_code VARCHAR(50) UNIQUE NOT NULL,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    role VARCHAR(50) NOT NULL DEFAULT 'User',
    department VARCHAR(100),
    password VARCHAR(255) NOT NULL,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Projects Table
CREATE TABLE IF NOT EXISTS projects (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_code VARCHAR(50) UNIQUE NOT NULL,
    project_name VARCHAR(200) NOT NULL,
    client_name VARCHAR(200),
    location VARCHAR(200),
    start_date DATE,
    end_date DATE,
    budget DECIMAL(15,2),
    status VARCHAR(50) DEFAULT 'Active',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Vendors Table
CREATE TABLE IF NOT EXISTS vendors (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    vendor_code VARCHAR(50) UNIQUE NOT NULL,
    vendor_name VARCHAR(200) NOT NULL,
    contact_person VARCHAR(100),
    phone VARCHAR(50),
    email VARCHAR(100),
    address TEXT,
    gst_number VARCHAR(50),
    pan_number VARCHAR(50),
    bank_details TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
-- Material Indents Table
CREATE TABLE IF NOT EXISTS material_indents (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    indent_number VARCHAR(50) UNIQUE NOT NULL,
    project_id UUID REFERENCES projects(id),
    indent_date DATE NOT NULL,
    required_date DATE,
    requested_by VARCHAR(100),
    department VARCHAR(100),
    status VARCHAR(50) DEFAULT 'Pending',
    approved_by UUID REFERENCES users(id),
    approved_date TIMESTAMP,
    remarks TEXT,
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Material Items for Indents
CREATE TABLE IF NOT EXISTS indent_items (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    indent_id UUID REFERENCES material_indents(id) ON DELETE CASCADE,
    item_description VARCHAR(200) NOT NULL,
    unit VARCHAR(20),
    quantity DECIMAL(12,2),
    rate DECIMAL(12,2),
    amount DECIMAL(12,2),
    remarks TEXT
);

-- Purchase Orders Table
CREATE TABLE IF NOT EXISTS purchase_orders (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    po_number VARCHAR(50) UNIQUE NOT NULL,
    project_id UUID REFERENCES projects(id),
    vendor_id UUID REFERENCES vendors(id),
    po_date DATE NOT NULL,
    delivery_date DATE,
    total_amount DECIMAL(15,2) DEFAULT 0,
    status VARCHAR(50) DEFAULT 'Pending',
    approved_by UUID REFERENCES users(id),
    approved_date TIMESTAMP,
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- PO Items Table
CREATE TABLE IF NOT EXISTS po_items (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    po_id UUID REFERENCES purchase_orders(id) ON DELETE CASCADE,
    item_description VARCHAR(200) NOT NULL,
    unit VARCHAR(20),
    quantity DECIMAL(12,2),
    rate DECIMAL(12,2),
    amount DECIMAL(12,2)
);
-- Bills Table
CREATE TABLE IF NOT EXISTS bills (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    bill_number VARCHAR(50) UNIQUE NOT NULL,
    project_id UUID REFERENCES projects(id),
    vendor_id UUID REFERENCES vendors(id),
    bill_date DATE NOT NULL,
    bill_amount DECIMAL(15,2) NOT NULL,
    tax_amount DECIMAL(15,2) DEFAULT 0,
    total_amount DECIMAL(15,2) NOT NULL,
    status VARCHAR(50) DEFAULT 'Pending',
    submitted_by VARCHAR(100),
    received_date DATE,
    approved_by UUID REFERENCES users(id),
    approved_date TIMESTAMP,
    payment_status VARCHAR(50) DEFAULT 'Unpaid',
    payment_date DATE,
    remarks TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Goods Received Notes (GRN)
CREATE TABLE IF NOT EXISTS grn (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    grn_number VARCHAR(50) UNIQUE NOT NULL,
    po_id UUID REFERENCES purchase_orders(id),
    project_id UUID REFERENCES projects(id),
    vendor_id UUID REFERENCES vendors(id),
    grn_date DATE NOT NULL,
    received_by VARCHAR(100),
    status VARCHAR(50) DEFAULT 'Pending',
    remarks TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- GRN Items
CREATE TABLE IF NOT EXISTS grn_items (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    grn_id UUID REFERENCES grn(id) ON DELETE CASCADE,
    po_item_id UUID REFERENCES po_items(id),
    item_description VARCHAR(200),
    quantity DECIMAL(12,2),
    accepted_quantity DECIMAL(12,2),
    rejected_quantity DECIMAL(12,2),
    unit VARCHAR(20),
    remarks TEXT
);

-- Quotations
CREATE TABLE IF NOT EXISTS quotations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    quotation_number VARCHAR(50) UNIQUE NOT NULL,
    project_id UUID REFERENCES projects(id),
    vendor_id UUID REFERENCES vendors(id),
    quotation_date DATE,
    valid_until DATE,
    total_amount DECIMAL(15,2),
    status VARCHAR(50) DEFAULT 'Pending',
    remarks TEXT,
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Quotation Items
CREATE TABLE IF NOT EXISTS quotation_items (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    quotation_id UUID REFERENCES quotations(id) ON DELETE CASCADE,
    item_description VARCHAR(200),
    quantity DECIMAL(12,2),
    unit VARCHAR(20),
    rate DECIMAL(12,2),
    amount DECIMAL(12,2)
);

-- Settings/Parameters Table
CREATE TABLE IF NOT EXISTS settings (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    setting_key VARCHAR(100) UNIQUE NOT NULL,
    setting_value TEXT,
    description VARCHAR(200),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Insert default admin user (password: admin123)
INSERT INTO users (user_code, name, email, role, password) 
VALUES ('ADMIN', 'Administrator', 'admin@buildpro.com', 'Admin', '$2a$10$YourHashedPasswordHere');
-- Enable UUID
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- QS Certifications
CREATE TABLE IF NOT EXISTS qs_certifications (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID REFERENCES projects(id),
    indent_id UUID REFERENCES material_indents(id),
    po_id UUID REFERENCES purchase_orders(id),
    qs_cert_number VARCHAR(50) UNIQUE NOT NULL,
    certification_date DATE,
    certified_quantity DECIMAL(12,2),
    certified_amount DECIMAL(15,2),
    certified_by VARCHAR(100),
    qs_remarks TEXT,
    status VARCHAR(50) DEFAULT 'Pending',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- QS Measurements
CREATE TABLE IF NOT EXISTS qs_measurements (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID REFERENCES projects(id),
    item_description VARCHAR(200),
    unit VARCHAR(20),
    agreed_rate DECIMAL(12,2),
    market_rate DECIMAL(12,2),
    variance_percent DECIMAL(10,2),
    qs_notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- QS Work Bills
CREATE TABLE IF NOT EXISTS qs_work_bills (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID REFERENCES projects(id),
    bill_number VARCHAR(50) UNIQUE NOT NULL,
    bill_date DATE,
    contractor_name VARCHAR(200),
    work_description TEXT,
    gross_amount DECIMAL(15,2),
    deduction_amount DECIMAL(15,2),
    net_amount DECIMAL(15,2),
    retention_percentage DECIMAL(5,2),
    retention_amount DECIMAL(15,2),
    certified_by VARCHAR(100),
    certified_date DATE,
    status VARCHAR(50) DEFAULT 'Pending',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- QA Inspections
CREATE TABLE IF NOT EXISTS qa_inspections (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID REFERENCES projects(id),
    inspection_number VARCHAR(50) UNIQUE NOT NULL,
    inspection_date DATE NOT NULL,
    inspection_type VARCHAR(50),
    location VARCHAR(200),
    work_category VARCHAR(100),
    inspector_name VARCHAR(100),
    checklist_items JSONB,
    findings TEXT,
    severity VARCHAR(20),
    status VARCHAR(50) DEFAULT 'Pending',
    follow_up_required BOOLEAN DEFAULT false,
    follow_up_date DATE,
    closure_date DATE,
    remarks TEXT,
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- QA NCR
CREATE TABLE IF NOT EXISTS qa_ncr (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID REFERENCES projects(id),
    ncr_number VARCHAR(50) UNIQUE NOT NULL,
    ncr_date DATE NOT NULL,
    description TEXT NOT NULL,
    root_cause TEXT,
    corrective_action TEXT,
    preventive_action TEXT,
    responsible_person VARCHAR(100),
    target_date DATE,
    closure_date DATE,
    status VARCHAR(50) DEFAULT 'Open',
    severity VARCHAR(20),
    ncr_type VARCHAR(50),
    location VARCHAR(200),
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- QA Test Reports
CREATE TABLE IF NOT EXISTS qa_test_reports (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID REFERENCES projects(id),
    test_report_number VARCHAR(50) UNIQUE NOT NULL,
    test_date DATE NOT NULL,
    test_type VARCHAR(100),
    sample_id VARCHAR(50),
    sample_location VARCHAR(200),
    test_results JSONB,
    test_conclusion VARCHAR(20),
    tested_by VARCHAR(100),
    witnessed_by VARCHAR(100),
    lab_name VARCHAR(200),
    lab_report_number VARCHAR(50),
    remarks TEXT,
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- QA Checklists
CREATE TABLE IF NOT EXISTS qa_checklists (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID REFERENCES projects(id),
    checklist_name VARCHAR(200) NOT NULL,
    category VARCHAR(100),
    description TEXT,
    items JSONB NOT NULL,
    is_active BOOLEAN DEFAULT true,
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- QA Material Tests
CREATE TABLE IF NOT EXISTS qa_material_tests (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID REFERENCES projects(id),
    material_name VARCHAR(200) NOT NULL,
    supplier_name VARCHAR(200),
    supplier_contact VARCHAR(100),
    batch_number VARCHAR(50),
    quantity DECIMAL(12,2),
    unit VARCHAR(20),
    invoice_number VARCHAR(50),
    test_date DATE NOT NULL,
    test_parameters JSONB,
    test_results JSONB,
    result VARCHAR(20),
    lab_report_number VARCHAR(50),
    remarks TEXT,
    status VARCHAR(50) DEFAULT 'Pending',
    approved_by VARCHAR(100),
    approved_date DATE,
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);