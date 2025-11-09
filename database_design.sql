-- =====================================================
-- COLLEGE DEPARTMENT WEBSITE DATABASE DESIGN
-- =====================================================
-- Database: MySQL/MariaDB
-- Author: MiniMax Agent
-- Date: 2025-11-09
-- =====================================================

-- Create Database
CREATE DATABASE IF NOT EXISTS college_department_db;
USE college_department_db;

-- =====================================================
-- CORE TABLES
-- =====================================================

-- 1. Department Information Table
CREATE TABLE department_info (
    id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(255) NOT NULL DEFAULT 'Computer Science Department',
    description TEXT,
    mission TEXT,
    vision TEXT,
    about_us TEXT,
    establishment_year YEAR,
    address TEXT,
    phone VARCHAR(20),
    email VARCHAR(100),
    website_url VARCHAR(255),
    logo_url VARCHAR(500),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

-- 2. Faculty Members Table
CREATE TABLE faculty_members (
    id INT PRIMARY KEY AUTO_INCREMENT,
    employee_id VARCHAR(20) UNIQUE NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    title VARCHAR(150) NOT NULL,
    designation VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    phone VARCHAR(20),
    department_id INT DEFAULT 1,
    specialization TEXT,
    qualification TEXT,
    experience_years INT DEFAULT 0,
    image_url VARCHAR(500),
    bio TEXT,
    achievements TEXT,
    linkedin_url VARCHAR(500),
    research_interests TEXT,
    office_location VARCHAR(100),
    is_head_of_department BOOLEAN DEFAULT FALSE,
    is_active BOOLEAN DEFAULT TRUE,
    display_order INT DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_department (department_id),
    INDEX idx_active_faculty (is_active)
);

-- 3. Courses Table
CREATE TABLE courses (
    id INT PRIMARY KEY AUTO_INCREMENT,
    course_code VARCHAR(20) UNIQUE NOT NULL,
    course_title VARCHAR(255) NOT NULL,
    course_description TEXT,
    credits DECIMAL(3,1),
    semester INT,
    year INT,
    prerequisites TEXT,
    learning_outcomes TEXT,
    syllabus TEXT,
    instructor_id INT,
    is_elective BOOLEAN DEFAULT FALSE,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (instructor_id) REFERENCES faculty_members(id) ON DELETE SET NULL,
    INDEX idx_course_code (course_code),
    INDEX idx_instructor (instructor_id)
);

-- 4. News & Articles Table
CREATE TABLE news_articles (
    id INT PRIMARY KEY AUTO_INCREMENT,
    title VARCHAR(500) NOT NULL,
    slug VARCHAR(500) UNIQUE NOT NULL,
    content TEXT,
    excerpt TEXT,
    author_id INT,
    category_id INT,
    featured_image_url VARCHAR(500),
    is_published BOOLEAN DEFAULT FALSE,
    is_featured BOOLEAN DEFAULT FALSE,
    published_at DATETIME,
    views_count INT DEFAULT 0,
    reading_time_minutes INT,
    tags TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (author_id) REFERENCES faculty_members(id) ON DELETE SET NULL,
    FOREIGN KEY (category_id) REFERENCES news_categories(id) ON DELETE SET NULL,
    INDEX idx_published (is_published),
    INDEX idx_featured (is_featured),
    INDEX idx_published_at (published_at),
    FULLTEXT INDEX ft_title_content (title, content)
);

-- 5. News Categories Table
CREATE TABLE news_categories (
    id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) UNIQUE NOT NULL,
    slug VARCHAR(100) UNIQUE NOT NULL,
    description TEXT,
    color VARCHAR(7) DEFAULT '#007bff',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 6. Achievements Table
CREATE TABLE achievements (
    id INT PRIMARY KEY AUTO_INCREMENT,
    title VARCHAR(500) NOT NULL,
    description TEXT,
    type ENUM('student', 'faculty', 'department', 'alumni') NOT NULL,
    category ENUM('academic', 'research', 'competition', 'award', 'publication', 'other') NOT NULL,
    recipient_name VARCHAR(255) NOT NULL,
    recipient_id INT,
    achievement_date DATE,
    featured_image_url VARCHAR(500),
    is_featured BOOLEAN DEFAULT FALSE,
    display_order INT DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (recipient_id) REFERENCES faculty_members(id) ON DELETE SET NULL,
    INDEX idx_type (type),
    INDEX idx_category (category),
    INDEX idx_featured (is_featured),
    INDEX idx_date (achievement_date)
);

-- 7. Events Table
CREATE TABLE events (
    id INT PRIMARY KEY AUTO_INCREMENT,
    title VARCHAR(500) NOT NULL,
    slug VARCHAR(500) UNIQUE NOT NULL,
    description TEXT,
    event_date DATETIME NOT NULL,
    end_date DATETIME,
    location VARCHAR(255),
    max_participants INT,
    registration_required BOOLEAN DEFAULT FALSE,
    registration_deadline DATETIME,
    featured_image_url VARCHAR(500),
    is_published BOOLEAN DEFAULT FALSE,
    is_featured BOOLEAN DEFAULT FALSE,
    organizer_id INT,
    event_type ENUM('seminar', 'workshop', 'conference', 'hackathon', 'webinar', 'other') NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (organizer_id) REFERENCES faculty_members(id) ON DELETE SET NULL,
    INDEX idx_event_date (event_date),
    INDEX idx_published (is_published),
    INDEX idx_featured (is_featured)
);

-- 8. Contact Form Submissions Table
CREATE TABLE contact_submissions (
    id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) NOT NULL,
    phone VARCHAR(20),
    subject VARCHAR(500),
    message TEXT NOT NULL,
    inquiry_type ENUM('general', 'admission', 'academic', 'research', 'collaboration', 'other') DEFAULT 'general',
    status ENUM('new', 'in_progress', 'resolved', 'archived') DEFAULT 'new',
    assigned_to INT,
    admin_response TEXT,
    responded_at DATETIME,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (assigned_to) REFERENCES faculty_members(id) ON DELETE SET NULL,
    INDEX idx_status (status),
    INDEX idx_inquiry_type (inquiry_type),
    INDEX idx_created_at (created_at)
);

-- 9. Gallery Table
CREATE TABLE gallery (
    id INT PRIMARY KEY AUTO_INCREMENT,
    title VARCHAR(255) NOT NULL,
    description TEXT,
    image_url VARCHAR(500) NOT NULL,
    thumbnail_url VARCHAR(500),
    category_id INT,
    alt_text VARCHAR(255),
    uploaded_by INT,
    is_featured BOOLEAN DEFAULT FALSE,
    display_order INT DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (category_id) REFERENCES gallery_categories(id) ON DELETE SET NULL,
    FOREIGN KEY (uploaded_by) REFERENCES faculty_members(id) ON DELETE SET NULL,
    INDEX idx_category (category_id),
    INDEX idx_featured (is_featured)
);

-- 10. Gallery Categories Table
CREATE TABLE gallery_categories (
    id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) UNIQUE NOT NULL,
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 11. Quick Links Table
CREATE TABLE quick_links (
    id INT PRIMARY KEY AUTO_INCREMENT,
    title VARCHAR(255) NOT NULL,
    url VARCHAR(500) NOT NULL,
    icon_class VARCHAR(100),
    display_order INT DEFAULT 0,
    is_external BOOLEAN DEFAULT FALSE,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 12. Site Settings Table
CREATE TABLE site_settings (
    id INT PRIMARY KEY AUTO_INCREMENT,
    setting_key VARCHAR(100) UNIQUE NOT NULL,
    setting_value TEXT,
    setting_type ENUM('text', 'number', 'boolean', 'json') DEFAULT 'text',
    description TEXT,
    is_public BOOLEAN DEFAULT TRUE,
    updated_by INT,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (updated_by) REFERENCES faculty_members(id) ON DELETE SET NULL
);

-- 13. Users/Administrators Table
CREATE TABLE admin_users (
    id INT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(50) UNIQUE NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    role ENUM('admin', 'editor', 'viewer') DEFAULT 'editor',
    is_active BOOLEAN DEFAULT TRUE,
    last_login_at DATETIME,
    created_by INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (created_by) REFERENCES admin_users(id) ON DELETE SET NULL
);

-- =====================================================
-- INSERT INITIAL DATA
-- =====================================================

-- Insert Department Information
INSERT INTO department_info (name, description, mission, vision, about_us, establishment_year, address, phone, email) VALUES 
('Computer Science Department', 'Our department is at the forefront of computer science education and research.', 'To advance the field of computer science through cutting-edge research, to provide a world-class education that prepares students for leadership roles, and to leverage technology to solve real-world problems and make a positive impact on society.', 'To be a leading computer science department known for innovation, research excellence, and producing industry-ready professionals.', 'Our department is at the forefront of computer science education and research. We are committed to providing a dynamic learning environment that fosters innovation, critical thinking, and a passion for technology. Our curriculum is designed to equip students with the knowledge and skills needed to excel in the ever-evolving tech industry.', 1990, 'Campus, Ramana, S. No. 103, Shahu College Rd, Parvati, Pune, Maharashtra 411009', '(020) 24218901', 'info@csdept.edu');

-- Insert News Categories
INSERT INTO news_categories (name, slug, description, color) VALUES
('Research', 'research', 'Research-related news and updates', '#28a745'),
('Event', 'event', 'Events, seminars, and workshops', '#17a2b8'),
('Announcement', 'announcement', 'General announcements', '#ffc107'),
('Student', 'student', 'Student-related news', '#6f42c1'),
('Faculty', 'faculty', 'Faculty achievements and news', '#fd7e14');

-- Insert Gallery Categories
INSERT INTO gallery_categories (name, description) VALUES
('Campus', 'Campus facilities and infrastructure'),
('Events', 'Department events and activities'),
('Students', 'Student life and activities'),
('Research', 'Research labs and projects'),
('Faculty', 'Faculty and staff');

-- Insert Quick Links
INSERT INTO quick_links (title, url, icon_class, display_order) VALUES
('Student Portal', '/student-portal', 'fas fa-user-graduate', 1),
('Faculty Portal', '/faculty-portal', 'fas fa-chalkboard-teacher', 2),
('Course Catalog', '/courses', 'fas fa-book', 3),
('Research', '/research', 'fas fa-microscope', 4),
('Admissions', '/admissions', 'fas fa-graduation-cap', 5),
('Contact', '/contact', 'fas fa-envelope', 6);

-- Insert Sample Faculty Members
INSERT INTO faculty_members (employee_id, first_name, last_name, title, designation, email, specialization, is_head_of_department, display_order) VALUES
('FAC001', 'Rama', 'Gaikwad', 'Head of Department', 'Professor', 'rama.gaikwad@csdept.edu', 'Machine Learning', TRUE, 1),
('FAC002', 'Amruta', 'More', 'Professor', 'Professor', 'amruta.more@csdept.edu', 'Cybersecurity, Network Protocols', FALSE, 2),
('FAC003', 'Pranjali', 'More', 'Professor', 'Professor', 'pranjali.more@csdept.edu', 'Data Science, Big Data Analytics', FALSE, 3),
('FAC004', 'Chetna', 'Upasani', 'Professor', 'Professor', 'chetna.upasani@csdept.edu', 'Software Engineering, Agile Methodologies', FALSE, 4),
('FAC005', 'Jitendra', 'Musale', 'Professor', 'Professor', 'jitendra.musale@csdept.edu', 'Human-Computer Interaction, Artificial Intelligence', FALSE, 5),
('FAC006', 'Anil', 'Lohar', 'Professor', 'Professor', 'anil.lohar@csdept.edu', 'Computer Graphics, Virtual Reality', FALSE, 6);

-- Insert Sample Courses
INSERT INTO courses (course_code, course_title, course_description, credits, semester, year, instructor_id) VALUES
('CS101', 'Introduction to Programming', 'Fundamentals of programming using Python. Covers variables, control structures, functions, and basic data structures.', 4.0, 1, 1, 1),
('CS201', 'Data Structures and Algorithms', 'In-depth study of data structures like trees, graphs, and hash tables, along with fundamental algorithms for sorting, searching, and optimization.', 4.0, 3, 2, 2),
('CS301', 'Operating Systems', 'Principles of modern operating systems, including process management, memory management, file systems, and concurrency.', 3.5, 5, 3, 3),
('CS305', 'Database Management Systems', 'Design and implementation of database systems. Topics include SQL, relational algebra, and database normalization.', 3.5, 5, 3, 4),
('CS410', 'Artificial Intelligence', 'Introduction to the theory and practice of AI. Covers search, knowledge representation, machine learning, and natural language processing.', 3.0, 7, 4, 1),
('CS450', 'Computer Networks', 'A comprehensive look at network architecture and protocols, focusing on the layers of the Internet protocol suite.', 3.0, 7, 4, 2);

-- Insert Sample News Articles
INSERT INTO news_articles (title, slug, content, excerpt, category_id, is_published, published_at) VALUES
('Department Awarded Grant for AI Research', 'department-awarded-grant-ai-research', 'The National Science Foundation has awarded our department a $1.5 million grant to further our research in ethical AI and machine learning models. This funding will support multiple research projects and doctoral student positions.', 'The National Science Foundation has awarded our department a $1.5 million grant to further our research in ethical AI and machine learning models.', 1, TRUE, '2024-10-26 10:00:00'),
('Annual Hackathon "CodeFest 2024" Announced', 'annual-hackathon-codefest-2024', 'Join us for our annual 24-hour hackathon on November 15-16. This year''s theme is "Tech for Good". Prizes and internship opportunities await! Registration opens next week.', 'Join us for our annual 24-hour hackathon on November 15-16. This year''s theme is "Tech for Good". Prizes and internship opportunities await!', 2, TRUE, '2024-10-22 14:30:00'),
('New Cybersecurity Lab Opens', 'new-cybersecurity-lab-opens', 'We are thrilled to unveil our new state-of-the-art cybersecurity lab, equipped with the latest tools to provide students with hands-on experience. The lab includes virtual environments, penetration testing tools, and network simulation equipment.', 'We are thrilled to unveil our new state-of-the-art cybersecurity lab, equipped with the latest tools to provide students with hands-on experience.', 3, TRUE, '2024-10-18 09:15:00');

-- Insert Sample Achievements
INSERT INTO achievements (title, type, category, recipient_name, is_featured, display_order) VALUES
('1st Place at ACM ICPC Regional Contest', 'student', 'competition', 'John Doe', TRUE, 1),
('Published paper on Quantum Computing in "Nature"', 'faculty', 'publication', 'Dr. Pranjali More', TRUE, 2),
('Awarded "Center of Excellence" by the National Board of Education', 'department', 'award', 'CS Department', TRUE, 3),
('Won the International Rover Challenge', 'student', 'competition', 'Student Team "CodeCrafters"', TRUE, 4);

-- Insert Sample Site Settings
INSERT INTO site_settings (setting_key, setting_value, setting_type, description) VALUES
('site_title', 'Computer Science Department', 'text', 'Website title'),
('site_description', 'Innovating the future, one line of code at a time.', 'text', 'Website description'),
('contact_phone', '(020) 24218901', 'text', 'Primary contact phone'),
('contact_email', 'info@csdept.edu', 'text', 'Primary contact email'),
('admissions_email', 'admissions@csdept.edu', 'text', 'Admissions contact email'),
('hero_title', 'Welcome to the Computer Science Department', 'text', 'Homepage hero section title'),
('hero_subtitle', 'Innovating the future, one line of code at a time.', 'text', 'Homepage hero section subtitle'),
('google_maps_embed_url', 'https://www.google.com/maps/embed?pb=!1m18!1m12!1m3!1d4399.704348275735!2d73.84084347519094!3d18.490711582597015!2m3!1f0!2f0!3f0!3m2!1i1024!2i768!4f13.1!3m3!1m2!1s0x3bc2c0070ebbe9fb%3A0x5542022087677a78!2sAnantrao%20Pawar%20College%20Of%20Engineering%20%26%20Research(APCOER)!5e1!3m2!1sen!2sin!4v1762162724760!5m2!1sen!2sin', 'text', 'Google Maps embed URL'),
('news_articles_per_page', '6', 'number', 'Number of news articles to display per page'),
('faculty_members_per_page', '12', 'number', 'Number of faculty members to display per page'),
('enable_contact_form', 'true', 'boolean', 'Enable/disable contact form'),
('maintenance_mode', 'false', 'boolean', 'Enable/disable maintenance mode');

-- =====================================================
-- CREATE VIEWS FOR EASY QUERIES
-- =====================================================

-- Active Faculty View
CREATE VIEW active_faculty AS
SELECT id, employee_id, first_name, last_name, title, designation, email, specialization, image_url, is_head_of_department, display_order
FROM faculty_members
WHERE is_active = TRUE
ORDER BY display_order, last_name, first_name;

-- Published News View
CREATE VIEW published_news AS
SELECT n.id, n.title, n.slug, n.excerpt, n.featured_image_url, n.published_at, n.views_count, n.tags,
       nc.name as category_name, nc.color as category_color,
       CONCAT(f.first_name, ' ', f.last_name) as author_name
FROM news_articles n
LEFT JOIN news_categories nc ON n.category_id = nc.id
LEFT JOIN faculty_members f ON n.author_id = f.id
WHERE n.is_published = TRUE AND n.published_at <= NOW()
ORDER BY n.published_at DESC;

-- Featured Achievements View
CREATE VIEW featured_achievements AS
SELECT a.id, a.title, a.description, a.recipient_name, a.achievement_date, a.featured_image_url,
       a.type, a.category
FROM achievements a
WHERE a.is_featured = TRUE
ORDER BY a.display_order, a.achievement_date DESC;

-- Upcoming Events View
CREATE VIEW upcoming_events AS
SELECT id, title, slug, description, event_date, end_date, location, event_type, featured_image_url
FROM events
WHERE is_published = TRUE AND event_date >= NOW()
ORDER BY event_date ASC;

-- =====================================================
-- CREATE STORED PROCEDURES
-- =====================================================

DELIMITER //

-- Procedure to get faculty by ID
CREATE PROCEDURE GetFacultyById(IN faculty_id INT)
BEGIN
    SELECT * FROM faculty_members WHERE id = faculty_id AND is_active = TRUE;
END//

-- Procedure to get courses by semester
CREATE PROCEDURE GetCoursesBySemester(IN sem INT, IN yr INT)
BEGIN
    SELECT c.*, CONCAT(f.first_name, ' ', f.last_name) as instructor_name
    FROM courses c
    LEFT JOIN faculty_members f ON c.instructor_id = f.id
    WHERE c.semester = sem AND c.year = yr AND c.is_active = TRUE
    ORDER BY c.course_code;
END//

-- Procedure to search news articles
CREATE PROCEDURE SearchNews(IN search_term VARCHAR(255), IN category_id INT, IN limit_count INT)
BEGIN
    SELECT n.id, n.title, n.slug, n.excerpt, n.featured_image_url, n.published_at, n.views_count,
           nc.name as category_name, nc.color as category_color
    FROM news_articles n
    LEFT JOIN news_categories nc ON n.category_id = nc.id
    WHERE n.is_published = TRUE 
      AND n.published_at <= NOW()
      AND (search_term IS NULL OR MATCH(n.title, n.content) AGAINST(search_term IN NATURAL LANGUAGE MODE))
      AND (category_id IS NULL OR n.category_id = category_id)
    ORDER BY n.published_at DESC
    LIMIT limit_count;
END//

-- Procedure to submit contact form
CREATE PROCEDURE SubmitContactForm(
    IN form_name VARCHAR(255),
    IN form_email VARCHAR(255),
    IN form_phone VARCHAR(20),
    IN form_subject VARCHAR(500),
    IN form_message TEXT,
    IN form_inquiry_type ENUM('general', 'admission', 'academic', 'research', 'collaboration', 'other')
)
BEGIN
    INSERT INTO contact_submissions (name, email, phone, subject, message, inquiry_type)
    VALUES (form_name, form_email, form_phone, form_subject, form_message, form_inquiry_type);
    
    SELECT LAST_INSERT_ID() as submission_id;
END//

DELIMITER ;

-- =====================================================
-- CREATE INDEXES FOR PERFORMANCE
-- =====================================================

-- Additional indexes for better performance
CREATE INDEX idx_faculty_name ON faculty_members(first_name, last_name);
CREATE INDEX idx_courses_active ON courses(is_active, semester, year);
CREATE INDEX idx_news_published_date ON news_articles(is_published, published_at);
CREATE INDEX idx_achievements_type_featured ON achievements(type, is_featured);
CREATE INDEX idx_contact_status_date ON contact_submissions(status, created_at);
CREATE INDEX idx_settings_public ON site_settings(is_public, setting_key);

-- =====================================================
-- CREATE TRIGGERS FOR AUDIT TRAIL
-- =====================================================

DELIMITER //

-- Trigger to log faculty member updates
CREATE TRIGGER faculty_update_log
AFTER UPDATE ON faculty_members
FOR EACH ROW
BEGIN
    INSERT INTO audit_log (table_name, record_id, action, old_values, new_values, user_id, timestamp)
    VALUES ('faculty_members', NEW.id, 'UPDATE', JSON_OBJECT('is_active', OLD.is_active, 'display_order', OLD.display_order), 
            JSON_OBJECT('is_active', NEW.is_active, 'display_order', NEW.display_order), 
            COALESCE(@current_user_id, 1), NOW());
END//

DELIMITER ;

-- =====================================================
-- SAMPLE QUERIES FOR ADMIN PANEL
-- =====================================================

-- Get dashboard statistics
/*
SELECT 
    (SELECT COUNT(*) FROM faculty_members WHERE is_active = TRUE) as total_faculty,
    (SELECT COUNT(*) FROM courses WHERE is_active = TRUE) as total_courses,
    (SELECT COUNT(*) FROM news_articles WHERE is_published = TRUE) as total_news,
    (SELECT COUNT(*) FROM contact_submissions WHERE status = 'new') as new_inquiries;
*/

-- Get recent activities
/*
SELECT 'news' as type, title as description, published_at as timestamp 
FROM news_articles WHERE is_published = TRUE
UNION ALL
SELECT 'achievement' as type, title as description, created_at as timestamp 
FROM achievements
ORDER BY timestamp DESC LIMIT 5;
*/

-- =====================================================
-- END OF DATABASE DESIGN
-- =====================================================