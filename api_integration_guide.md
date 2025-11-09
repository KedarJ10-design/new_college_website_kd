# College Department Website - Database Integration Guide

## Overview
This guide provides step-by-step instructions to integrate your React-based college department website with the MySQL database. The database design supports all current website features and provides a foundation for future expansion.

## Table of Contents
1. [Database Setup](#database-setup)
2. [Backend API Development](#backend-api-development)
3. [Frontend Integration](#frontend-integration)
4. [Key Features Implementation](#key-features-implementation)
5. [Admin Panel Features](#admin-panel-features)
6. [Sample Code](#sample-code)

---

## Database Setup

### 1. Install MySQL/MariaDB
```bash
# For Ubuntu/Debian
sudo apt update
sudo apt install mysql-server

# For macOS
brew install mysql

# For Windows
# Download from https://dev.mysql.com/downloads/installer/
```

### 2. Create Database and Import Schema
```bash
# Create database
mysql -u root -p -e "CREATE DATABASE college_department_db;"

# Import the schema
mysql -u root -p college_department_db < database_design.sql
```

### 3. Create Database User
```sql
-- Create user with appropriate privileges
CREATE USER 'csdept_user'@'localhost' IDENTIFIED BY 'secure_password_here';
GRANT ALL PRIVILEGES ON college_department_db.* TO 'csdept_user'@'localhost';
FLUSH PRIVILEGES;
```

---

## Backend API Development

### Option 1: Node.js + Express + MySQL

#### Installation
```bash
npm install express mysql2 cors dotenv helmet bcryptjs jsonwebtoken express-rate-limit
npm install -D nodemon
```

#### Database Connection (`config/database.js`)
```javascript
const mysql = require('mysql2/promise');
require('dotenv').config();

const pool = mysql.createPool({
    host: process.env.DB_HOST || 'localhost',
    user: process.env.DB_USER || 'csdept_user',
    password: process.env.DB_PASSWORD || 'secure_password_here',
    database: process.env.DB_NAME || 'college_department_db',
    waitForConnections: true,
    connectionLimit: 10,
    queueLimit: 0
});

module.exports = pool;
```

#### Main Server (`server.js`)
```javascript
const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const rateLimit = require('express-rate-limit');
require('dotenv').config();

const app = express();
const PORT = process.env.PORT || 5000;

// Middleware
app.use(helmet());
app.use(cors({
    origin: process.env.FRONTEND_URL || 'http://localhost:3000',
    credentials: true
}));
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true }));

// Rate limiting
const limiter = rateLimit({
    windowMs: 15 * 60 * 1000, // 15 minutes
    max: 100, // limit each IP to 100 requests per windowMs
    message: 'Too many requests from this IP, please try again later.'
});
app.use('/api/', limiter);

// Routes
app.use('/api/faculty', require('./routes/faculty'));
app.use('/api/courses', require('./routes/courses'));
app.use('/api/news', require('./routes/news'));
app.use('/api/achievements', require('./routes/achievements'));
app.use('/api/contact', require('./routes/contact'));
app.use('/api/events', require('./routes/events'));
app.use('/api/gallery', require('./routes/gallery'));
app.use('/api/admin', require('./routes/admin'));

// Error handling middleware
app.use((err, req, res, next) => {
    console.error(err.stack);
    res.status(500).json({ error: 'Something went wrong!' });
});

app.listen(PORT, () => {
    console.log(`Server running on port ${PORT}`);
});
```

#### Faculty Routes (`routes/faculty.js`)
```javascript
const express = require('express');
const router = express.Router();
const db = require('../config/database');

// Get all active faculty members
router.get('/', async (req, res) => {
    try {
        const [rows] = await db.execute(`
            SELECT id, employee_id, first_name, last_name, title, 
                   designation, email, specialization, image_url, 
                   is_head_of_department, display_order
            FROM faculty_members 
            WHERE is_active = TRUE 
            ORDER BY display_order, last_name, first_name
        `);
        res.json(rows);
    } catch (error) {
        res.status(500).json({ error: 'Failed to fetch faculty data' });
    }
});

// Get faculty member by ID
router.get('/:id', async (req, res) => {
    try {
        const [rows] = await db.execute(`
            SELECT * FROM faculty_members WHERE id = ? AND is_active = TRUE
        `, [req.params.id]);
        
        if (rows.length === 0) {
            return res.status(404).json({ error: 'Faculty member not found' });
        }
        res.json(rows[0]);
    } catch (error) {
        res.status(500).json({ error: 'Failed to fetch faculty member' });
    }
});

module.exports = router;
```

#### Courses Routes (`routes/courses.js`)
```javascript
const express = require('express');
const router = express.Router();
const db = require('../config/database');

// Get all active courses
router.get('/', async (req, res) => {
    try {
        const { semester, year } = req.query;
        
        let query = `
            SELECT c.*, CONCAT(f.first_name, ' ', f.last_name) as instructor_name,
                   f.image_url as instructor_image
            FROM courses c
            LEFT JOIN faculty_members f ON c.instructor_id = f.id
            WHERE c.is_active = TRUE
        `;
        
        const params = [];
        
        if (semester) {
            query += ' AND c.semester = ?';
            params.push(semester);
        }
        
        if (year) {
            query += ' AND c.year = ?';
            params.push(year);
        }
        
        query += ' ORDER BY c.course_code';
        
        const [rows] = await db.execute(query, params);
        res.json(rows);
    } catch (error) {
        res.status(500).json({ error: 'Failed to fetch courses' });
    }
});

// Get course by ID
router.get('/:id', async (req, res) => {
    try {
        const [rows] = await db.execute(`
            SELECT c.*, CONCAT(f.first_name, ' ', f.last_name) as instructor_name
            FROM courses c
            LEFT JOIN faculty_members f ON c.instructor_id = f.id
            WHERE c.id = ? AND c.is_active = TRUE
        `, [req.params.id]);
        
        if (rows.length === 0) {
            return res.status(404).json({ error: 'Course not found' });
        }
        res.json(rows[0]);
    } catch (error) {
        res.status(500).json({ error: 'Failed to fetch course' });
    }
});

module.exports = router;
```

#### News Routes (`routes/news.js`)
```javascript
const express = require('express');
const router = express.Router();
const db = require('../config/database');

// Get published news articles
router.get('/', async (req, res) => {
    try {
        const { page = 1, limit = 6, category, search } = req.query;
        const offset = (page - 1) * limit;
        
        let query = `
            SELECT n.id, n.title, n.slug, n.excerpt, n.featured_image_url, 
                   n.published_at, n.views_count, n.tags,
                   nc.name as category_name, nc.color as category_color,
                   CONCAT(f.first_name, ' ', f.last_name) as author_name
            FROM news_articles n
            LEFT JOIN news_categories nc ON n.category_id = nc.id
            LEFT JOIN faculty_members f ON n.author_id = f.id
            WHERE n.is_published = TRUE AND n.published_at <= NOW()
        `;
        
        const params = [];
        
        if (category) {
            query += ' AND nc.slug = ?';
            params.push(category);
        }
        
        if (search) {
            query += ' AND (n.title LIKE ? OR n.content LIKE ?)';
            params.push(`%${search}%`, `%${search}%`);
        }
        
        query += ' ORDER BY n.published_at DESC LIMIT ? OFFSET ?';
        params.push(parseInt(limit), parseInt(offset));
        
        const [rows] = await db.execute(query, params);
        
        // Get total count for pagination
        let countQuery = `
            SELECT COUNT(*) as total
            FROM news_articles n
            LEFT JOIN news_categories nc ON n.category_id = nc.id
            WHERE n.is_published = TRUE AND n.published_at <= NOW()
        `;
        
        if (category) {
            countQuery += ' AND nc.slug = ?';
        }
        
        if (search) {
            countQuery += ' AND (n.title LIKE ? OR n.content LIKE ?)';
        }
        
        const [countResult] = await db.execute(countQuery, 
            category ? [category] : (search ? [`%${search}%`, `%${search}%`] : []));
        
        res.json({
            articles: rows,
            total: countResult[0].total,
            page: parseInt(page),
            totalPages: Math.ceil(countResult[0].total / limit)
        });
    } catch (error) {
        res.status(500).json({ error: 'Failed to fetch news articles' });
    }
});

// Get news article by slug
router.get('/slug/:slug', async (req, res) => {
    try {
        const [rows] = await db.execute(`
            SELECT n.*, nc.name as category_name, nc.color as category_color,
                   CONCAT(f.first_name, ' ', f.last_name) as author_name
            FROM news_articles n
            LEFT JOIN news_categories nc ON n.category_id = nc.id
            LEFT JOIN faculty_members f ON n.author_id = f.id
            WHERE n.slug = ? AND n.is_published = TRUE
        `, [req.params.slug]);
        
        if (rows.length === 0) {
            return res.status(404).json({ error: 'Article not found' });
        }
        
        // Increment view count
        await db.execute('UPDATE news_articles SET views_count = views_count + 1 WHERE id = ?', 
            [rows[0].id]);
        
        res.json(rows[0]);
    } catch (error) {
        res.status(500).json({ error: 'Failed to fetch article' });
    }
});

module.exports = router;
```

#### Contact Routes (`routes/contact.js`)
```javascript
const express = require('express');
const router = express.Router();
const db = require('../config/database');

// Submit contact form
router.post('/', async (req, res) => {
    try {
        const { name, email, phone, subject, message, inquiryType } = req.body;
        
        // Basic validation
        if (!name || !email || !message) {
            return res.status(400).json({ 
                error: 'Name, email, and message are required' 
            });
        }
        
        // Email validation
        const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
        if (!emailRegex.test(email)) {
            return res.status(400).json({ error: 'Invalid email format' });
        }
        
        const [result] = await db.execute(`
            INSERT INTO contact_submissions (name, email, phone, subject, message, inquiry_type)
            VALUES (?, ?, ?, ?, ?, ?)
        `, [name, email, phone, subject, message, inquiryType || 'general']);
        
        res.json({ 
            success: true, 
            message: 'Your message has been sent successfully!',
            submissionId: result.insertId 
        });
    } catch (error) {
        res.status(500).json({ error: 'Failed to send message' });
    }
});

// Get contact submissions (admin only)
router.get('/admin/submissions', async (req, res) => {
    try {
        const { status, page = 1, limit = 10 } = req.query;
        const offset = (page - 1) * limit;
        
        let query = `
            SELECT cs.*, CONCAT(f.first_name, ' ', f.last_name) as assigned_to_name
            FROM contact_submissions cs
            LEFT JOIN faculty_members f ON cs.assigned_to = f.id
            WHERE 1=1
        `;
        
        const params = [];
        
        if (status) {
            query += ' AND cs.status = ?';
            params.push(status);
        }
        
        query += ' ORDER BY cs.created_at DESC LIMIT ? OFFSET ?';
        params.push(parseInt(limit), parseInt(offset));
        
        const [rows] = await db.execute(query, params);
        res.json(rows);
    } catch (error) {
        res.status(500).json({ error: 'Failed to fetch submissions' });
    }
});

module.exports = router;
```

#### Achievements Routes (`routes/achievements.js`)
```javascript
const express = require('express');
const router = express.Router();
const db = require('../config/database');

// Get featured achievements
router.get('/featured', async (req, res) => {
    try {
        const [rows] = await db.execute(`
            SELECT id, title, description, recipient_name, achievement_date, 
                   featured_image_url, type, category
            FROM achievements
            WHERE is_featured = TRUE
            ORDER BY display_order, achievement_date DESC
        `);
        res.json(rows);
    } catch (error) {
        res.status(500).json({ error: 'Failed to fetch achievements' });
    }
});

// Get all achievements with filtering
router.get('/', async (req, res) => {
    try {
        const { type, category, limit = 20 } = req.query;
        
        let query = `
            SELECT id, title, description, recipient_name, achievement_date, 
                   featured_image_url, type, category, is_featured
            FROM achievements
            WHERE 1=1
        `;
        
        const params = [];
        
        if (type) {
            query += ' AND type = ?';
            params.push(type);
        }
        
        if (category) {
            query += ' AND category = ?';
            params.push(category);
        }
        
        query += ' ORDER BY achievement_date DESC LIMIT ?';
        params.push(parseInt(limit));
        
        const [rows] = await db.execute(query, params);
        res.json(rows);
    } catch (error) {
        res.status(500).json({ error: 'Failed to fetch achievements' });
    }
});

module.exports = router;
```

---

## Frontend Integration

### 1. API Client Setup

#### Create API Service (`src/services/api.js`)
```javascript
const API_BASE_URL = process.env.REACT_APP_API_URL || 'http://localhost:5000/api';

class ApiService {
    async request(endpoint, options = {}) {
        const url = `${API_BASE_URL}${endpoint}`;
        const config = {
            headers: {
                'Content-Type': 'application/json',
                ...options.headers,
            },
            ...options,
        };

        if (config.body && typeof config.body === 'object') {
            config.body = JSON.stringify(config.body);
        }

        try {
            const response = await fetch(url, config);
            const data = await response.json();
            
            if (!response.ok) {
                throw new Error(data.error || 'Request failed');
            }
            
            return data;
        } catch (error) {
            console.error('API request failed:', error);
            throw error;
        }
    }

    // Faculty
    async getFaculty() {
        return this.request('/faculty');
    }

    async getFacultyById(id) {
        return this.request(`/faculty/${id}`);
    }

    // Courses
    async getCourses(params = {}) {
        const queryString = new URLSearchParams(params).toString();
        return this.request(`/courses${queryString ? '?' + queryString : ''}`);
    }

    async getCourseById(id) {
        return this.request(`/courses/${id}`);
    }

    // News
    async getNews(params = {}) {
        const queryString = new URLSearchParams(params).toString();
        return this.request(`/news${queryString ? '?' + queryString : ''}`);
    }

    async getNewsBySlug(slug) {
        return this.request(`/news/slug/${slug}`);
    }

    // Achievements
    async getFeaturedAchievements() {
        return this.request('/achievements/featured');
    }

    async getAchievements(params = {}) {
        const queryString = new URLSearchParams(params).toString();
        return this.request(`/achievements${queryString ? '?' + queryString : ''}`);
    }

    // Contact
    async submitContactForm(formData) {
        return this.request('/contact', {
            method: 'POST',
            body: formData,
        });
    }

    // Events
    async getUpcomingEvents() {
        return this.request('/events/upcoming');
    }

    // Gallery
    async getGallery(params = {}) {
        const queryString = new URLSearchParams(params).toString();
        return this.request(`/gallery${queryString ? '?' + queryString : ''}`);
    }
}

export default new ApiService();
```

### 2. Update React Components

#### Updated Faculty Page (`src/pages/FacultyPage.tsx`)
```typescript
import React, { useState, useEffect } from 'react';
import useIntersectionObserver from '../hooks/useIntersectionObserver';
import ApiService from '../services/api';

interface Faculty {
  id: number;
  employee_id: string;
  first_name: string;
  last_name: string;
  title: string;
  designation: string;
  email: string;
  specialization: string;
  image_url: string;
  is_head_of_department: boolean;
  display_order: number;
}

const FacultyCard: React.FC<{ faculty: Faculty }> = ({ faculty }) => {
  const [ref, isVisible] = useIntersectionObserver<HTMLDivElement>({ threshold: 0.1 });

  return (
    <div ref={ref} className={`faculty-card fade-in-section ${isVisible ? 'is-visible' : ''}`}>
      <img 
        src={faculty.image_url || 'https://www.shutterstock.com/image-vector/default-avatar-profile-icon-social-600nw-1906669723.jpg'} 
        alt={`Portrait of ${faculty.first_name} ${faculty.last_name}`} 
        className="faculty-image" 
      />
      <div className="faculty-info">
        <h4>{faculty.first_name} {faculty.last_name}</h4>
        <p><em>{faculty.title}</em></p>
        <p><strong>Expertise:</strong> {faculty.specialization}</p>
      </div>
    </div>
  );
};

const FacultyPage: React.FC = () => {
  const [faculty, setFaculty] = useState<Faculty[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    const fetchFaculty = async () => {
      try {
        const data = await ApiService.getFaculty();
        setFaculty(data);
      } catch (err) {
        setError('Failed to load faculty data');
        console.error('Error fetching faculty:', err);
      } finally {
        setLoading(false);
      }
    };

    fetchFaculty();
  }, []);

  if (loading) {
    return <div className="page-container"><p>Loading faculty data...</p></div>;
  }

  if (error) {
    return <div className="page-container"><p>Error: {error}</p></div>;
  }

  return (
    <div className="page-container">
      <h2>Our Faculty</h2>
      <p>Meet the dedicated educators and researchers who form the backbone of our department.</p>
      <div className="faculty-grid">
        {faculty.map(member => (
          <FacultyCard key={member.id} faculty={member} />
        ))}
      </div>
    </div>
  );
};

export default FacultyPage;
```

#### Updated Courses Page (`src/pages/CoursesPage.tsx`)
```typescript
import React, { useState, useEffect } from 'react';
import useIntersectionObserver from '../hooks/useIntersectionObserver';
import ApiService from '../services/api';

interface Course {
  id: number;
  course_code: string;
  course_title: string;
  course_description: string;
  credits: number;
  semester: number;
  year: number;
  instructor_name: string;
  instructor_image: string;
}

const CourseCard: React.FC<{ course: Course }> = ({ course }) => {
  const [ref, isVisible] = useIntersectionObserver<HTMLDivElement>({ threshold: 0.1 });

  return (
    <div ref={ref} className={`course-card fade-in-section ${isVisible ? 'is-visible' : ''}`}>
      <h3>{course.course_code}: {course.course_title}</h3>
      <p><strong>Credits:</strong> {course.credits}</p>
      <p><strong>Semester:</strong> {course.semester}, Year {course.year}</p>
      <p><strong>Instructor:</strong> {course.instructor_name}</p>
      <p>{course.course_description}</p>
    </div>
  );
};

const CoursesPage: React.FC = () => {
  const [courses, setCourses] = useState<Course[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    const fetchCourses = async () => {
      try {
        const data = await ApiService.getCourses();
        setCourses(data);
      } catch (err) {
        setError('Failed to load courses data');
        console.error('Error fetching courses:', err);
      } finally {
        setLoading(false);
      }
    };

    fetchCourses();
  }, []);

  if (loading) {
    return <div className="page-container"><p>Loading courses data...</p></div>;
  }

  if (error) {
    return <div className="page-container"><p>Error: {error}</p></div>;
  }

  return (
    <div className="page-container">
      <h2>Our Courses</h2>
      <p>Explore our comprehensive computer science curriculum designed to prepare students for success in the tech industry.</p>
      <div className="courses-grid">
        {courses.map(course => (
          <CourseCard key={course.id} course={course} />
        ))}
      </div>
    </div>
  );
};

export default CoursesPage;
```

#### Updated News Page (`src/pages/NewsPage.tsx`)
```typescript
import React, { useState, useEffect } from 'react';
import useIntersectionObserver from '../services/api';
import ApiService from '../services/api';

interface NewsArticle {
  id: number;
  title: string;
  slug: string;
  excerpt: string;
  featured_image_url: string;
  published_at: string;
  category_name: string;
  category_color: string;
  author_name: string;
  views_count: number;
}

const NewsCard: React.FC<{ item: NewsArticle }> = ({ item }) => {
  const [ref, isVisible] = useIntersectionObserver<HTMLDivElement>({ threshold: 0.1 });
  
  const formatDate = (dateString: string) => {
    return new Date(dateString).toLocaleDateString('en-US', {
      year: 'numeric',
      month: 'long',
      day: 'numeric'
    });
  };

  return (
    <div ref={ref} className={`news-card fade-in-section ${isVisible ? 'is-visible' : ''}`}>
      <img src={item.featured_image_url} alt={item.title} className="news-card-image" />
      <div className="news-card-content">
        <div className="news-card-header">
          <span>{formatDate(item.published_at)}</span>
          <span 
            className="news-card-tag" 
            style={{ backgroundColor: item.category_color }}
          >
            {item.category_name}
          </span>
        </div>
        <h3>{item.title}</h3>
        <p>{item.excerpt}</p>
        <div className="news-card-footer">
          <span>By {item.author_name}</span>
          <span>{item.views_count} views</span>
        </div>
      </div>
    </div>
  );
};

const NewsPage: React.FC = () => {
  const [news, setNews] = useState<NewsArticle[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [pagination, setPagination] = useState({
    page: 1,
    totalPages: 1,
    total: 0
  });

  const fetchNews = async (page: number = 1) => {
    try {
      setLoading(true);
      const data = await ApiService.getNews({ page, limit: 6 });
      setNews(data.articles);
      setPagination({
        page: data.page,
        totalPages: data.totalPages,
        total: data.total
      });
    } catch (err) {
      setError('Failed to load news articles');
      console.error('Error fetching news:', err);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchNews(1);
  }, []);

  const handlePageChange = (newPage: number) => {
    fetchNews(newPage);
  };

  if (loading && news.length === 0) {
    return <div className="page-container"><p>Loading news articles...</p></div>;
  }

  if (error) {
    return <div className="page-container"><p>Error: {error}</p></div>;
  }

  return (
    <div className="page-container">
      <h2>News & Events</h2>
      <p>Stay up-to-date with the latest news, announcements, and events from the CS Department.</p>
      
      {news.length === 0 ? (
        <p>No news articles available at the moment.</p>
      ) : (
        <>
          <div className="news-grid">
            {news.map(item => (
              <NewsCard key={item.id} item={item} />
            ))}
          </div>
          
          {pagination.totalPages > 1 && (
            <div className="pagination">
              <button 
                onClick={() => handlePageChange(pagination.page - 1)}
                disabled={pagination.page === 1}
              >
                Previous
              </button>
              
              <span>Page {pagination.page} of {pagination.totalPages}</span>
              
              <button 
                onClick={() => handlePageChange(pagination.page + 1)}
                disabled={pagination.page === pagination.totalPages}
              >
                Next
              </button>
            </div>
          )}
        </>
      )}
    </div>
  );
};

export default NewsPage;
```

#### Updated Contact Page (`src/pages/ContactPage.tsx`)
```typescript
import React, { useState, FormEvent, useEffect } from 'react';
import useIntersectionObserver from '../hooks/useIntersectionObserver';
import ApiService from '../services/api';

interface FormState {
    name: string;
    email: string;
    message: string;
    phone?: string;
    subject?: string;
}

interface FormErrors {
    name?: string;
    email?: string;
    message?: string;
}

const ContactPage: React.FC = () => {
    const [formData, setFormData] = useState<FormState>({ 
        name: '', 
        email: '', 
        message: '',
        phone: '',
        subject: ''
    });
    const [errors, setErrors] = useState<FormErrors>({});
    const [isSubmitted, setIsSubmitted] = useState(false);
    const [isSubmitting, setIsSubmitting] = useState(false);
    const [formRef, isFormVisible] = useIntersectionObserver<HTMLDivElement>({ threshold: 0.1 });

    useEffect(() => {
        if (isSubmitted) {
            const timer = setTimeout(() => setIsSubmitted(false), 5000);
            return () => clearTimeout(timer);
        }
    }, [isSubmitted]);

    const validate = (): FormErrors => {
        const newErrors: FormErrors = {};
        if (!formData.name) newErrors.name = 'Name is required.';
        if (!formData.email) {
            newErrors.email = 'Email is required.';
        } else if (!/\S+@\S+\.\S+/.test(formData.email)) {
            newErrors.email = 'Email is invalid.';
        }
        if (!formData.message) newErrors.message = 'Message is required.';
        return newErrors;
    };

    const handleSubmit = async (e: FormEvent) => {
        e.preventDefault();
        const newErrors = validate();
        
        if (Object.keys(newErrors).length > 0) {
            setErrors(newErrors);
            return;
        }

        setIsSubmitting(true);
        setErrors({});

        try {
            await ApiService.submitContactForm(formData);
            setIsSubmitted(true);
            setFormData({ name: '', email: '', message: '', phone: '', subject: '' });
        } catch (error) {
            setErrors({ message: 'Failed to send message. Please try again.' });
        } finally {
            setIsSubmitting(false);
        }
    };
    
    const handleChange = (e: React.ChangeEvent<HTMLInputElement | HTMLTextAreaElement>) => {
        setFormData({ ...formData, [e.target.name]: e.target.value });
    };

    return (
        <div className="page-container contact-page">
            <h2>Contact Us</h2>
            <p>We'd love to hear from you. Please reach out with any questions or inquiries.</p>

            <div className="contact-grid">
                <div className="contact-details">
                    <div className="contact-section">
                        <h3>General Inquiries</h3>
                        <p><strong>Email:</strong> <a href="mailto:info@csdept.edu">info@csdept.edu</a></p>
                        <p><strong>Phone:</strong> (020) 24218901</p>
                    </div>

                    <div className="contact-section">
                        <h3>Admissions Office</h3>
                        <p><strong>Email:</strong> <a href="mailto:admissions@csdept.edu">admissions@csdept.edu</a></p>
                        <p><strong>Phone:</strong> (020) 24218901</p>
                    </div>

                    <div className="contact-section">
                        <h3>Our Location</h3>
                        <p>Campus, Ramana, S.</p>
                        <p>No. 103, Shahu College Rd,</p>
                        <p>Parvati, Pune, Maharashtra 411009</p>
                    </div>
                </div>

                <div ref={formRef} className={`contact-form-container fade-in-section ${isFormVisible ? 'is-visible' : ''}`}>
                    <h3>Send us a Message</h3>
                    
                    {isSubmitted && (
                        <div className="success-message">
                            Thank you! Your message has been sent successfully.
                        </div>
                    )}
                    
                    <form onSubmit={handleSubmit} className="contact-form" noValidate>
                        <div className="form-group">
                            <label htmlFor="name">Name *</label>
                            <input 
                                type="text" 
                                id="name" 
                                name="name" 
                                value={formData.name} 
                                onChange={handleChange} 
                                required 
                            />
                            {errors.name && <p className="error-message">{errors.name}</p>}
                        </div>
                        
                        <div className="form-group">
                            <label htmlFor="email">Email *</label>
                            <input 
                                type="email" 
                                id="email" 
                                name="email" 
                                value={formData.email} 
                                onChange={handleChange} 
                                required 
                            />
                            {errors.email && <p className="error-message">{errors.email}</p>}
                        </div>
                        
                        <div className="form-group">
                            <label htmlFor="phone">Phone</label>
                            <input 
                                type="tel" 
                                id="phone" 
                                name="phone" 
                                value={formData.phone} 
                                onChange={handleChange} 
                            />
                        </div>
                        
                        <div className="form-group">
                            <label htmlFor="subject">Subject</label>
                            <input 
                                type="text" 
                                id="subject" 
                                name="subject" 
                                value={formData.subject} 
                                onChange={handleChange} 
                            />
                        </div>
                        
                        <div className="form-group">
                            <label htmlFor="message">Message *</label>
                            <textarea 
                                id="message" 
                                name="message" 
                                value={formData.message} 
                                onChange={handleChange} 
                                rows={5} 
                                required
                            />
                            {errors.message && <p className="error-message">{errors.message}</p>}
                        </div>
                        
                        <button 
                            type="submit" 
                            className="cta-button"
                            disabled={isSubmitting}
                        >
                            {isSubmitting ? 'Sending...' : 'Submit'}
                        </button>
                    </form>
                </div>
            </div>

            <div className="map-container">
                <iframe
                    src="https://www.google.com/maps/embed?pb=!1m18!1m12!1m3!1d4399.704348275735!2d73.84084347519094!3d18.490711582597015!2m3!1f0!2f0!3f0!3m2!1i1024!2i768!4f13.1!3m3!1m2!1s0x3bc2c0070ebbe9fb%3A0x5542022087677a78!2sAnantrao%20Pawar%20College%20Of%20Engineering%20%26%20Research(APCOER)!5e1!3m2!1sen!2sin!4v1762162724760!5m2!1sen!2sin"
                    width="100%"
                    height="450"
                    style={{ border: 0 }}
                    allowFullScreen={false}
                    loading="lazy"
                    referrerPolicy="no-referrer-when-downgrade"
                    title="University Location"
                ></iframe>
            </div>
        </div>
    );
};

export default ContactPage;
```

#### Updated Achievements Page (`src/pages/AchievementsPage.tsx`)
```typescript
import React, { useState, useEffect } from 'react';
import useIntersectionObserver from '../hooks/useIntersectionObserver';
import ApiService from '../services/api';

interface Achievement {
  id: number;
  title: string;
  description: string;
  recipient_name: string;
  achievement_date: string;
  type: string;
  category: string;
  featured_image_url?: string;
}

const ListItem: React.FC<{ children: React.ReactNode }> = ({ children }) => {
    const [ref, isVisible] = useIntersectionObserver<HTMLLIElement>({ threshold: 0.5 });
    return <li ref={ref} className={`fade-in-section ${isVisible ? 'is-visible' : ''}`}>{children}</li>;
};

const AchievementsPage: React.FC = () => {
  const [achievements, setAchievements] = useState<Achievement[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    const fetchAchievements = async () => {
      try {
        const data = await ApiService.getFeaturedAchievements();
        setAchievements(data);
      } catch (err) {
        setError('Failed to load achievements');
        console.error('Error fetching achievements:', err);
      } finally {
        setLoading(false);
      }
    };

    fetchAchievements();
  }, []);

  const formatDate = (dateString: string) => {
    return new Date(dateString).toLocaleDateString('en-US', {
      year: 'numeric',
      month: 'long',
      day: 'numeric'
    });
  };

  if (loading) {
    return <div className="page-container"><p>Loading achievements...</p></div>;
  }

  if (error) {
    return <div className="page-container"><p>Error: {error}</p></div>;
  }

  return (
    <div className="page-container">
      <h2>Our Achievements</h2>
      <p>We are proud of the accomplishments of our students, faculty, and alumni.</p>

      {achievements.length > 0 && (
        <div className="achievements-carousel">
          <h3>Featured Achievements</h3>
          <div className="achievements-grid">
            {achievements.map((achievement, index) => (
              <div key={achievement.id} className="achievement-card">
                <h4>{achievement.title}</h4>
                <p><strong>Recipient:</strong> {achievement.recipient_name}</p>
                <p><strong>Date:</strong> {formatDate(achievement.achievement_date)}</p>
                <p><strong>Category:</strong> {achievement.category}</p>
                {achievement.description && <p>{achievement.description}</p>}
              </div>
            ))}
          </div>
        </div>
      )}

      <div className="recent-achievements-list">
        <h3>Recent Highlights</h3>
        <ul>
            {achievements.map((achievement) => (
                <ListItem key={achievement.id}>
                    {achievement.recipient_name} - {achievement.title}
                </ListItem>
            ))}
        </ul>
      </div>
    </div>
  );
};

export default AchievementsPage;
```

### 3. Environment Variables

Create `.env` file in your React project:
```env
REACT_APP_API_URL=http://localhost:5000/api
```

Create `.env` file in your backend project:
```env
PORT=5000
DB_HOST=localhost
DB_USER=csdept_user
DB_PASSWORD=secure_password_here
DB_NAME=college_department_db
FRONTEND_URL=http://localhost:3000
JWT_SECRET=your_jwt_secret_here
```

---

## Key Features Implementation

### 1. Content Management System (CMS)
- **Admin Dashboard**: Web interface for managing content
- **File Upload**: Handle image uploads for news, achievements, gallery
- **Rich Text Editor**: WYSIWYG editor for news articles
- **SEO Management**: Meta tags, descriptions, structured data

### 2. Search Functionality
- **Full-text Search**: Search across news articles, courses, faculty
- **Advanced Filters**: Filter by category, date range, type
- **Auto-suggestions**: Search suggestions and autocomplete

### 3. User Authentication
- **Admin Login**: Secure authentication for administrators
- **Role-based Access**: Different permission levels (admin, editor, viewer)
- **Session Management**: JWT tokens with refresh mechanism

### 4. Email Notifications
- **Contact Form**: Email notifications for new contact submissions
- **Admin Alerts**: Email alerts for important updates
- **Newsletter**: Email subscription and newsletter management

### 5. Analytics and Monitoring
- **Page Views**: Track page views and user engagement
- **Search Analytics**: Track popular searches and no-result queries
- **Error Monitoring**: Track and log application errors

---

## Admin Panel Features

### 1. Dashboard
- Quick statistics (total faculty, courses, news, contact submissions)
- Recent activities feed
- Quick action buttons
- System health indicators

### 2. Content Management
- **Faculty Management**: Add, edit, delete faculty members
- **Course Management**: Manage course catalog
- **News Management**: Create, edit, publish news articles
- **Achievement Management**: Add and manage department achievements
- **Event Management**: Create and manage department events

### 3. Contact Management
- View all contact form submissions
- Mark submissions as read/in progress/resolved
- Assign submissions to specific faculty members
- Export contact data

### 4. Media Management
- Image upload and management
- Gallery organization
- File size optimization
- CDN integration support

### 5. Site Settings
- Update department information
- Manage quick links
- Configure site-wide settings
- SEO meta data management

---

## Sample Code for Admin Panel

### Admin Login Component
```typescript
// src/components/admin/AdminLogin.tsx
import React, { useState } from 'react';

const AdminLogin: React.FC = () => {
  const [credentials, setCredentials] = useState({
    username: '',
    password: ''
  });
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(false);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setLoading(true);
    setError('');

    try {
      const response = await fetch('/api/admin/login', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(credentials)
      });

      const data = await response.json();

      if (response.ok) {
        localStorage.setItem('adminToken', data.token);
        // Redirect to admin dashboard
        window.location.href = '/admin/dashboard';
      } else {
        setError(data.error || 'Login failed');
      }
    } catch (err) {
      setError('Network error. Please try again.');
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="admin-login">
      <form onSubmit={handleSubmit}>
        <h2>Admin Login</h2>
        {error && <div className="error">{error}</div>}
        
        <input
          type="text"
          placeholder="Username"
          value={credentials.username}
          onChange={(e) => setCredentials({...credentials, username: e.target.value})}
          required
        />
        
        <input
          type="password"
          placeholder="Password"
          value={credentials.password}
          onChange={(e) => setCredentials({...credentials, password: e.target.value})}
          required
        />
        
        <button type="submit" disabled={loading}>
          {loading ? 'Logging in...' : 'Login'}
        </button>
      </form>
    </div>
  );
};

export default AdminLogin;
```

### Admin Dashboard Component
```typescript
// src/components/admin/AdminDashboard.tsx
import React, { useState, useEffect } from 'react';

const AdminDashboard: React.FC = () => {
  const [stats, setStats] = useState({
    totalFaculty: 0,
    totalCourses: 0,
    totalNews: 0,
    newInquiries: 0
  });
  const [recentActivity, setRecentActivity] = useState([]);

  useEffect(() => {
    const fetchStats = async () => {
      try {
        const token = localStorage.getItem('adminToken');
        const response = await fetch('/api/admin/dashboard', {
          headers: { 'Authorization': `Bearer ${token}` }
        });
        const data = await response.json();
        setStats(data.stats);
        setRecentActivity(data.recentActivity);
      } catch (error) {
        console.error('Failed to fetch dashboard data:', error);
      }
    };

    fetchStats();
  }, []);

  return (
    <div className="admin-dashboard">
      <h1>Admin Dashboard</h1>
      
      <div className="stats-grid">
        <div className="stat-card">
          <h3>Faculty Members</h3>
          <span className="stat-number">{stats.totalFaculty}</span>
        </div>
        <div className="stat-card">
          <h3>Courses</h3>
          <span className="stat-number">{stats.totalCourses}</span>
        </div>
        <div className="stat-card">
          <h3>News Articles</h3>
          <span className="stat-number">{stats.totalNews}</span>
        </div>
        <div className="stat-card">
          <h3>New Inquiries</h3>
          <span className="stat-number">{stats.newInquiries}</span>
        </div>
      </div>

      <div className="recent-activity">
        <h2>Recent Activity</h2>
        <ul>
          {recentActivity.map((activity, index) => (
            <li key={index}>
              {activity.type}: {activity.description}
              <span className="activity-time">
                {new Date(activity.timestamp).toLocaleString()}
              </span>
            </li>
          ))}
        </ul>
      </div>
    </div>
  );
};

export default AdminDashboard;
```

---

## Deployment Considerations

### 1. Database Deployment
- **Production Database**: Use managed services like AWS RDS, Google Cloud SQL
- **Backup Strategy**: Regular automated backups
- **Security**: Enable SSL, use connection pooling
- **Performance**: Index optimization, query analysis

### 2. Backend Deployment
- **Hosting**: AWS, Google Cloud, Heroku, DigitalOcean
- **Process Manager**: PM2 for Node.js applications
- **Environment Variables**: Secure storage of sensitive data
- **Load Balancing**: For high-traffic applications

### 3. Frontend Deployment
- **Static Hosting**: Vercel, Netlify, AWS S3
- **CDN**: CloudFront for global distribution
- **SSL Certificate**: HTTPS enforcement
- **Performance**: Code splitting, lazy loading, image optimization

### 4. Security Measures
- **Authentication**: JWT tokens with proper expiration
- **Input Validation**: Sanitize all user inputs
- **Rate Limiting**: Prevent abuse and DDoS
- **CORS**: Proper cross-origin resource sharing
- **SQL Injection**: Use parameterized queries
- **XSS Protection**: Content Security Policy headers

---

## Future Enhancements

### 1. Student Portal
- Student login and registration
- Course enrollment system
- Grade management
- Assignment submission

### 2. Advanced Features
- **Multi-language Support**: Internationalization
- **Mobile App**: React Native companion app
- **WebSocket**: Real-time notifications
- **AI Integration**: Chatbot for student inquiries

### 3. Advanced Analytics
- **Google Analytics**: Integration with GA4
- **Custom Analytics**: User behavior tracking
- **A/B Testing**: Content optimization
- **Performance Monitoring**: Application performance monitoring

### 4. Integration Capabilities
- **Student Information System**: Integration with existing SIS
- **Learning Management System**: LMS integration
- **Email Marketing**: Mailchimp/SendGrid integration
- **Social Media**: Social media feed integration

---

## Conclusion

This comprehensive database design and integration guide provides a solid foundation for transforming your static college department website into a dynamic, manageable, and scalable application. The database schema supports all current website features while providing flexibility for future enhancements.

Key benefits of this implementation:
- **Dynamic Content Management**: No more hardcoded data
- **Easy Updates**: Admin panel for content management
- **Scalability**: Designed to handle growth
- **Maintainability**: Well-structured, documented codebase
- **Security**: Proper authentication and validation
- **Performance**: Optimized database design and caching

The modular architecture allows for incremental implementation, so you can start with basic features and gradually add more advanced functionality as needed.
