#!/bin/bash

# =====================================================
# College Department Website - Database Setup Script
# =====================================================
# This script automates the database setup process
# Author: MiniMax Agent
# Date: 2025-11-09
# =====================================================

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if MySQL is installed
check_mysql() {
    print_status "Checking MySQL installation..."
    
    if command -v mysql &> /dev/null; then
        print_success "MySQL is installed"
        mysql --version
    else
        print_error "MySQL is not installed"
        print_status "Please install MySQL first:"
        echo "  Ubuntu/Debian: sudo apt update && sudo apt install mysql-server"
        echo "  macOS: brew install mysql"
        echo "  Windows: Download from https://dev.mysql.com/downloads/installer/"
        exit 1
    fi
}

# Check if MySQL service is running
check_mysql_service() {
    print_status "Checking MySQL service status..."
    
    if systemctl is-active --quiet mysql 2>/dev/null || systemctl is-active --quiet mysqld 2>/dev/null; then
        print_success "MySQL service is running"
    elif pgrep -x "mysqld" > /dev/null; then
        print_success "MySQL process is running"
    else
        print_warning "MySQL service is not running"
        print_status "Please start MySQL service:"
        echo "  Ubuntu/Debian: sudo systemctl start mysql"
        echo "  macOS: brew services start mysql"
        echo "  Windows: Start MySQL from Services or command line"
        exit 1
    fi
}

# Get MySQL root password
get_mysql_password() {
    print_status "Setting up MySQL configuration..."
    
    echo "Please enter your MySQL root password (leave empty if no password):"
    read -s mysql_password
    echo
}

# Create database and user
setup_database() {
    print_status "Setting up database and user..."
    
    # Create database
    mysql_command="mysql -u root"
    if [ ! -z "$mysql_password" ]; then
        mysql_command="$mysql_command -p$mysql_password"
    fi
    
    # Create database
    $mysql_command -e "CREATE DATABASE IF NOT EXISTS college_department_db;" || {
        print_error "Failed to create database. Please check your MySQL credentials."
        exit 1
    }
    
    # Create user
    $mysql_command -e "CREATE USER IF NOT EXISTS 'csdept_user'@'localhost' IDENTIFIED BY 'SecureP@ssw0rd2024';" || {
        print_error "Failed to create user. User might already exist."
    }
    
    # Grant privileges
    $mysql_command -e "GRANT ALL PRIVILEGES ON college_department_db.* TO 'csdept_user'@'localhost';" || {
        print_error "Failed to grant privileges."
        exit 1
    }
    
    $mysql_command -e "FLUSH PRIVILEGES;" || {
        print_error "Failed to flush privileges."
        exit 1
    }
    
    print_success "Database and user created successfully"
}

# Import database schema
import_schema() {
    print_status "Importing database schema..."
    
    mysql_command="mysql -u root"
    if [ ! -z "$mysql_password" ]; then
        mysql_command="$mysql_command -p$mysql_password"
    fi
    
    # Check if schema file exists
    if [ ! -f "database_design.sql" ]; then
        print_error "database_design.sql file not found in current directory"
        exit 1
    fi
    
    # Import schema
    $mysql_command college_department_db < database_design.sql || {
        print_error "Failed to import database schema"
        exit 1
    }
    
    print_success "Database schema imported successfully"
}

# Create environment files
create_env_files() {
    print_status "Creating environment files..."
    
    # Create backend .env file
    cat > backend/.env << EOF
# Database Configuration
DB_HOST=localhost
DB_USER=csdept_user
DB_PASSWORD=SecureP@ssw0rd2024
DB_NAME=college_department_db

# Server Configuration
PORT=5000
NODE_ENV=development

# Frontend URL (for CORS)
FRONTEND_URL=http://localhost:3000

# JWT Secret (generate a random string for production)
JWT_SECRET=your-super-secret-jwt-key-change-this-in-production

# Email Configuration (optional)
EMAIL_HOST=smtp.gmail.com
EMAIL_PORT=587
EMAIL_USER=your-email@gmail.com
EMAIL_PASS=your-app-password

# File Upload Configuration
MAX_FILE_SIZE=10485760
UPLOAD_PATH=./uploads
EOF

    # Create frontend .env file
    cat > frontend/.env << EOF
# API Configuration
REACT_APP_API_URL=http://localhost:5000/api

# Application Configuration
REACT_APP_SITE_TITLE=Computer Science Department
REACT_APP_SITE_DESCRIPTION=Innovating the future, one line of code at a time

# Contact Information
REACT_APP_CONTACT_EMAIL=info@csdept.edu
REACT_APP_CONTACT_PHONE=(020) 24218901
REACT_APP_ADMISSIONS_EMAIL=admissions@csdept.edu
EOF

    print_success "Environment files created"
}

# Install dependencies
install_dependencies() {
    print_status "Installing Node.js dependencies..."
    
    # Install backend dependencies
    if [ -d "backend" ]; then
        print_status "Installing backend dependencies..."
        cd backend
        npm install
        cd ..
        print_success "Backend dependencies installed"
    else
        print_warning "Backend directory not found, skipping backend dependencies"
    fi
    
    # Install frontend dependencies
    if [ -d "frontend" ]; then
        print_status "Installing frontend dependencies..."
        cd frontend
        npm install
        cd ..
        print_success "Frontend dependencies installed"
    else
        print_warning "Frontend directory not found, skipping frontend dependencies"
    fi
}

# Test database connection
test_connection() {
    print_status "Testing database connection..."
    
    mysql_command="mysql -u csdept_user -pSecureP@ssw0rd2024"
    
    # Test connection
    $mysql_command -e "SELECT COUNT(*) as faculty_count FROM college_department_db.faculty_members;" || {
        print_error "Database connection failed"
        exit 1
    }
    
    print_success "Database connection test passed"
}

# Create startup scripts
create_startup_scripts() {
    print_status "Creating startup scripts..."
    
    # Create start script
    cat > start.sh << 'EOF'
#!/bin/bash

# Start both backend and frontend servers
echo "Starting College Department Website..."

# Start backend server
echo "Starting backend server..."
cd backend
npm start &
BACKEND_PID=$!

# Wait a moment for backend to start
sleep 3

# Start frontend server
echo "Starting frontend server..."
cd ../frontend
npm start &
FRONTEND_PID=$!

echo "Both servers started successfully!"
echo "Backend: http://localhost:5000"
echo "Frontend: http://localhost:3000"
echo "Press Ctrl+C to stop both servers"

# Wait for interrupt
trap "kill $BACKEND_PID $FRONTEND_PID; exit" INT
wait
EOF

    chmod +x start.sh
    
    # Create stop script
    cat > stop.sh << 'EOF'
#!/bin/bash

echo "Stopping College Department Website..."

# Kill Node.js processes
pkill -f "npm start"
pkill -f "react-scripts"
pkill -f "node.*server.js"

echo "All processes stopped"
EOF

    chmod +x stop.sh
    
    print_success "Startup scripts created (start.sh, stop.sh)"
}

# Display summary
display_summary() {
    print_success "Setup completed successfully!"
    echo
    echo "========================================="
    echo "College Department Website - Setup Summary"
    echo "========================================="
    echo
    echo "Database Information:"
    echo "  - Database Name: college_department_db"
    echo "  - Username: csdept_user"
    echo "  - Password: SecureP@ssw0rd2024"
    echo
    echo "Application URLs:"
    echo "  - Frontend: http://localhost:3000"
    echo "  - Backend API: http://localhost:5000"
    echo "  - API Documentation: http://localhost:5000/api-docs"
    echo
    echo "Files Created:"
    echo "  - Database schema: database_design.sql"
    echo "  - API integration guide: api_integration_guide.md"
    echo "  - Environment files: backend/.env, frontend/.env"
    echo "  - Startup scripts: start.sh, stop.sh"
    echo
    echo "Next Steps:"
    echo "  1. Review the api_integration_guide.md for detailed implementation"
    echo "  2. Set up your React components to use the API"
    echo "  3. Create an admin panel for content management"
    echo "  4. Deploy to production when ready"
    echo
    echo "Quick Start:"
    echo "  ./start.sh    - Start both servers"
    echo "  ./stop.sh     - Stop all servers"
    echo
    print_warning "Security Note:"
    echo "  Please change the default database password before deploying to production!"
    echo
}

# Main execution
main() {
    echo "========================================="
    echo "College Department Website Setup"
    echo "========================================="
    echo
    
    # Check prerequisites
    check_mysql
    check_mysql_service
    
    # Get user input
    get_mysql_password
    
    # Setup process
    setup_database
    import_schema
    create_env_files
    install_dependencies
    test_connection
    create_startup_scripts
    
    # Display summary
    display_summary
}

# Run main function
main

print_success "Setup script completed!"
