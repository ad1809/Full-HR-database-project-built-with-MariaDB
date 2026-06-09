-- ============================================================
--  HR & Employee Management System
--  Database: MariaDB
--  Author  : Adam Tarek — Data Analyst Portfolio Project
--  GitHub  : github.com/ad1809
-- ============================================================

-- ────────────────────────────────────────────────────────────
--  0. DATABASE SETUP
-- ────────────────────────────────────────────────────────────
CREATE DATABASE IF NOT EXISTS hr_system
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE hr_system;

-- ────────────────────────────────────────────────────────────
--  1. SCHEMA — TABLES
-- ────────────────────────────────────────────────────────────

CREATE TABLE departments (
    dept_id       INT            AUTO_INCREMENT PRIMARY KEY,
    dept_name     VARCHAR(100)   NOT NULL UNIQUE,
    location      VARCHAR(100),
    manager_id    INT            DEFAULT NULL,          -- FK added after employees
    created_at    DATETIME       DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE job_titles (
    title_id      INT            AUTO_INCREMENT PRIMARY KEY,
    title_name    VARCHAR(100)   NOT NULL UNIQUE,
    min_salary    DECIMAL(10,2)  NOT NULL,
    max_salary    DECIMAL(10,2)  NOT NULL,
    CONSTRAINT chk_salary_range CHECK (min_salary <= max_salary)
);

CREATE TABLE employees (
    emp_id          INT            AUTO_INCREMENT PRIMARY KEY,
    first_name      VARCHAR(50)    NOT NULL,
    last_name       VARCHAR(50)    NOT NULL,
    email           VARCHAR(150)   NOT NULL UNIQUE,
    phone           VARCHAR(20),
    hire_date       DATE           NOT NULL,
    birth_date      DATE,
    gender          ENUM('M','F','Other'),
    dept_id         INT            NOT NULL,
    title_id        INT            NOT NULL,
    manager_id      INT            DEFAULT NULL,       -- self-reference
    employment_type ENUM('Full-Time','Part-Time','Contract') DEFAULT 'Full-Time',
    status          ENUM('Active','On-Leave','Terminated') DEFAULT 'Active',
    created_at      DATETIME       DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_emp_dept    FOREIGN KEY (dept_id)    REFERENCES departments(dept_id),
    CONSTRAINT fk_emp_title   FOREIGN KEY (title_id)   REFERENCES job_titles(title_id),
    CONSTRAINT fk_emp_manager FOREIGN KEY (manager_id) REFERENCES employees(emp_id)
);

-- Back-fill departments.manager_id FK
ALTER TABLE departments
    ADD CONSTRAINT fk_dept_manager
    FOREIGN KEY (manager_id) REFERENCES employees(emp_id)
    ON DELETE SET NULL;

CREATE TABLE salaries (
    salary_id     INT             AUTO_INCREMENT PRIMARY KEY,
    emp_id        INT             NOT NULL,
    amount        DECIMAL(10,2)   NOT NULL,
    effective_from DATE           NOT NULL,
    effective_to  DATE            DEFAULT NULL,        -- NULL = current salary
    reason        VARCHAR(200)    DEFAULT 'Initial',
    created_at    DATETIME        DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_sal_emp  FOREIGN KEY (emp_id) REFERENCES employees(emp_id),
    CONSTRAINT chk_sal_amt CHECK (amount > 0)
);

CREATE TABLE attendance (
    attend_id     INT             AUTO_INCREMENT PRIMARY KEY,
    emp_id        INT             NOT NULL,
    work_date     DATE            NOT NULL,
    check_in      TIME,
    check_out     TIME,
    status        ENUM('Present','Absent','Late','Half-Day','Holiday') DEFAULT 'Present',
    notes         VARCHAR(300),
    CONSTRAINT fk_att_emp  FOREIGN KEY (emp_id) REFERENCES employees(emp_id),
    UNIQUE KEY uq_att_emp_date (emp_id, work_date)
);

CREATE TABLE leaves (
    leave_id      INT             AUTO_INCREMENT PRIMARY KEY,
    emp_id        INT             NOT NULL,
    leave_type    ENUM('Annual','Sick','Unpaid','Maternity','Emergency') NOT NULL,
    start_date    DATE            NOT NULL,
    end_date      DATE            NOT NULL,
    days_count    INT             GENERATED ALWAYS AS (DATEDIFF(end_date, start_date) + 1) STORED,
    reason        VARCHAR(500),
    status        ENUM('Pending','Approved','Rejected') DEFAULT 'Pending',
    approved_by   INT             DEFAULT NULL,
    created_at    DATETIME        DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_leave_emp  FOREIGN KEY (emp_id)       REFERENCES employees(emp_id),
    CONSTRAINT fk_leave_mgr  FOREIGN KEY (approved_by)  REFERENCES employees(emp_id),
    CONSTRAINT chk_leave_dates CHECK (end_date >= start_date)
);

CREATE TABLE performance_reviews (
    review_id     INT             AUTO_INCREMENT PRIMARY KEY,
    emp_id        INT             NOT NULL,
    reviewer_id   INT             NOT NULL,
    review_period VARCHAR(20)     NOT NULL,            -- e.g. '2024-Q4'
    score         TINYINT         NOT NULL,            -- 1–5
    strengths     TEXT,
    improvements  TEXT,
    created_at    DATETIME        DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_rev_emp      FOREIGN KEY (emp_id)     REFERENCES employees(emp_id),
    CONSTRAINT fk_rev_reviewer FOREIGN KEY (reviewer_id) REFERENCES employees(emp_id),
    CONSTRAINT chk_rev_score   CHECK (score BETWEEN 1 AND 5)
);

CREATE TABLE payroll (
    payroll_id    INT             AUTO_INCREMENT PRIMARY KEY,
    emp_id        INT             NOT NULL,
    pay_month     DATE            NOT NULL,            -- first day of month
    base_salary   DECIMAL(10,2)   NOT NULL,
    bonus         DECIMAL(10,2)   DEFAULT 0,
    deductions    DECIMAL(10,2)   DEFAULT 0,
    net_pay       DECIMAL(10,2)   GENERATED ALWAYS AS (base_salary + bonus - deductions) STORED,
    paid_at       DATETIME        DEFAULT NULL,
    CONSTRAINT fk_pay_emp   FOREIGN KEY (emp_id) REFERENCES employees(emp_id),
    UNIQUE KEY uq_pay_emp_month (emp_id, pay_month)
);

-- ── Indexes for performance ──────────────────────────────────
CREATE INDEX idx_emp_dept    ON employees(dept_id);
CREATE INDEX idx_emp_status  ON employees(status);
CREATE INDEX idx_att_date    ON attendance(work_date);
CREATE INDEX idx_sal_emp     ON salaries(emp_id, effective_to);
CREATE INDEX idx_leave_emp   ON leaves(emp_id, status);
CREATE INDEX idx_pay_month   ON payroll(pay_month);


-- ────────────────────────────────────────────────────────────
--  2. SAMPLE DATA
-- ────────────────────────────────────────────────────────────

INSERT INTO departments (dept_name, location) VALUES
    ('Engineering',     'Cairo'),
    ('Human Resources', 'Cairo'),
    ('Sales',           'Alexandria'),
    ('Finance',         'Cairo'),
    ('Operations',      'Giza');

INSERT INTO job_titles (title_name, min_salary, max_salary) VALUES
    ('Junior Data Analyst',    4000,  7000),
    ('Senior Data Analyst',    8000, 14000),
    ('HR Specialist',          5000,  9000),
    ('HR Manager',            10000, 18000),
    ('Sales Representative',   4500,  8000),
    ('Sales Manager',         10000, 20000),
    ('Software Engineer',      8000, 16000),
    ('Finance Analyst',        6000, 12000),
    ('Operations Coordinator', 5000,  9000),
    ('CEO',                   25000, 50000);

INSERT INTO employees
    (first_name, last_name, email, phone, hire_date, birth_date,
     gender, dept_id, title_id, manager_id, employment_type, status)
VALUES
    ('Sara',    'Hassan',   'sara.hassan@company.com',   '01001111111', '2019-03-01', '1990-05-14', 'F', 4, 10, NULL,  'Full-Time', 'Active'),
    ('Ahmed',   'Tarek',    'ahmed.tarek@company.com',   '01002222222', '2020-06-15', '1995-08-22', 'M', 1, 7,  1,     'Full-Time', 'Active'),
    ('Mona',    'Samir',    'mona.samir@company.com',    '01003333333', '2021-01-10', '1993-02-18', 'F', 2, 4,  1,     'Full-Time', 'Active'),
    ('Karim',   'Ali',      'karim.ali@company.com',     '01004444444', '2021-09-01', '1997-11-30', 'M', 3, 6,  1,     'Full-Time', 'Active'),
    ('Nour',    'Mahmoud',  'nour.mahmoud@company.com',  '01005555555', '2022-03-20', '1996-07-05', 'F', 1, 1,  2,     'Full-Time', 'Active'),
    ('Omar',    'Fathy',    'omar.fathy@company.com',    '01006666666', '2022-07-01', '1994-04-12', 'M', 2, 3,  3,     'Full-Time', 'Active'),
    ('Hana',    'Adel',     'hana.adel@company.com',     '01007777777', '2023-01-15', '1998-09-28', 'F', 3, 5,  4,     'Part-Time', 'Active'),
    ('Youssef', 'Nabil',    'youssef.nabil@company.com', '01008888888', '2023-05-10', '1991-01-17', 'M', 4, 8,  1,     'Full-Time', 'Active'),
    ('Dina',    'Ramzy',    'dina.ramzy@company.com',    '01009999999', '2023-08-01', '1999-06-03', 'F', 1, 2,  2,     'Full-Time', 'Active'),
    ('Mustafa', 'Ibrahim',  'mustafa.ibrahim@company.com','01011111111','2024-01-01', '1992-12-25', 'M', 5, 9,  1,     'Contract',  'Active');

-- Set department managers
UPDATE departments SET manager_id = 3 WHERE dept_id = 2;
UPDATE departments SET manager_id = 4 WHERE dept_id = 3;
UPDATE departments SET manager_id = 2 WHERE dept_id = 1;
UPDATE departments SET manager_id = 8 WHERE dept_id = 4;
UPDATE departments SET manager_id = 10 WHERE dept_id = 5;

INSERT INTO salaries (emp_id, amount, effective_from, effective_to, reason) VALUES
    (1, 28000, '2019-03-01', '2022-12-31', 'Initial'),
    (1, 35000, '2023-01-01', NULL,          'Annual Review'),
    (2,  9000, '2020-06-15', '2022-05-31', 'Initial'),
    (2, 11500, '2022-06-01', NULL,          'Promotion'),
    (3, 13000, '2021-01-10', NULL,          'Initial'),
    (4, 14000, '2021-09-01', NULL,          'Initial'),
    (5,  5000, '2022-03-20', '2023-06-30', 'Initial'),
    (5,  6500, '2023-07-01', NULL,          'Merit Increase'),
    (6,  6000, '2022-07-01', NULL,          'Initial'),
    (7,  4500, '2023-01-15', NULL,          'Initial'),
    (8,  8500, '2023-05-10', NULL,          'Initial'),
    (9, 12000, '2023-08-01', NULL,          'Initial'),
    (10, 5500, '2024-01-01', NULL,          'Initial');

INSERT INTO attendance (emp_id, work_date, check_in, check_out, status) VALUES
    (1, '2024-12-01', '08:55', '17:05', 'Present'),
    (2, '2024-12-01', '09:20', '17:30', 'Late'),
    (3, '2024-12-01', '08:45', '17:00', 'Present'),
    (4, '2024-12-01', NULL,    NULL,     'Absent'),
    (5, '2024-12-01', '09:00', '13:00', 'Half-Day'),
    (1, '2024-12-02', '08:50', '17:10', 'Present'),
    (2, '2024-12-02', '09:00', '17:00', 'Present'),
    (3, '2024-12-02', '08:30', '17:00', 'Present'),
    (4, '2024-12-02', '09:15', '17:00', 'Late'),
    (5, '2024-12-02', '09:00', '17:00', 'Present'),
    (6, '2024-12-01', '08:55', '17:00', 'Present'),
    (7, '2024-12-01', '10:00', '14:00', 'Half-Day'),
    (8, '2024-12-01', '09:00', '17:30', 'Present'),
    (9, '2024-12-01', '08:45', '17:00', 'Present'),
    (10,'2024-12-01', NULL,    NULL,     'Absent');

INSERT INTO leaves (emp_id, leave_type, start_date, end_date, reason, status, approved_by) VALUES
    (2,  'Annual',    '2024-11-25', '2024-11-29', 'Family vacation',   'Approved', 1),
    (5,  'Sick',      '2024-12-03', '2024-12-04', 'Fever',             'Approved', 3),
    (7,  'Annual',    '2024-12-10', '2024-12-14', 'Personal trip',     'Pending',  NULL),
    (4,  'Emergency', '2024-12-01', '2024-12-01', 'Family emergency',  'Approved', 1),
    (9,  'Maternity', '2025-01-15', '2025-04-15', 'Maternity leave',   'Approved', 1),
    (6,  'Unpaid',    '2024-10-01', '2024-10-03', 'Personal reasons',  'Approved', 3),
    (1,  'Annual',    '2024-08-01', '2024-08-10', 'Summer vacation',   'Approved', NULL);

INSERT INTO performance_reviews (emp_id, reviewer_id, review_period, score, strengths, improvements) VALUES
    (2, 1, '2024-Q3', 4, 'Strong technical skills, delivers on time',        'Communication with stakeholders'),
    (3, 1, '2024-Q3', 5, 'Excellent leadership and team management',          'Delegation skills'),
    (4, 1, '2024-Q3', 3, 'Good sales numbers, meets targets',                 'Follow-up with clients'),
    (5, 2, '2024-Q3', 4, 'Fast learner, great analytical mindset',            'Documentation and reporting'),
    (6, 3, '2024-Q3', 3, 'Handles HR queries well',                           'Proactive problem solving'),
    (9, 2, '2024-Q3', 5, 'Strong data intuition, excellent at visualization', 'Time management'),
    (8, 1, '2024-Q3', 4, 'Accurate financial modeling',                       'Cross-department communication');

INSERT INTO payroll (emp_id, pay_month, base_salary, bonus, deductions, paid_at) VALUES
    (1,  '2024-11-01', 35000, 5000, 2000, '2024-11-30 10:00:00'),
    (2,  '2024-11-01', 11500, 1000,  500, '2024-11-30 10:00:00'),
    (3,  '2024-11-01', 13000, 2000,  800, '2024-11-30 10:00:00'),
    (4,  '2024-11-01', 14000, 3000, 1000, '2024-11-30 10:00:00'),
    (5,  '2024-11-01',  6500,  500,  300, '2024-11-30 10:00:00'),
    (6,  '2024-11-01',  6000,    0,  200, '2024-11-30 10:00:00'),
    (7,  '2024-11-01',  4500,    0,    0, '2024-11-30 10:00:00'),
    (8,  '2024-11-01',  8500, 1000,  400, '2024-11-30 10:00:00'),
    (9,  '2024-11-01', 12000, 1500,  600, '2024-11-30 10:00:00'),
    (10, '2024-11-01',  5500,    0,    0, '2024-11-30 10:00:00');


-- ────────────────────────────────────────────────────────────
--  3. VIEWS
-- ────────────────────────────────────────────────────────────

-- 3.1 Full Employee Profile
CREATE OR REPLACE VIEW vw_employee_profile AS
SELECT
    e.emp_id,
    CONCAT(e.first_name, ' ', e.last_name)  AS full_name,
    e.email,
    e.gender,
    e.hire_date,
    TIMESTAMPDIFF(YEAR, e.hire_date, CURDATE())    AS years_of_service,
    TIMESTAMPDIFF(YEAR, e.birth_date, CURDATE())   AS age,
    e.employment_type,
    e.status,
    d.dept_name,
    j.title_name,
    s.amount                                        AS current_salary,
    CONCAT(m.first_name, ' ', m.last_name)          AS manager_name
FROM employees e
JOIN departments d  ON e.dept_id   = d.dept_id
JOIN job_titles  j  ON e.title_id  = j.title_id
LEFT JOIN salaries s ON e.emp_id   = s.emp_id AND s.effective_to IS NULL
LEFT JOIN employees m ON e.manager_id = m.emp_id;

-- 3.2 Department Headcount & Payroll Summary
CREATE OR REPLACE VIEW vw_dept_summary AS
SELECT
    d.dept_id,
    d.dept_name,
    d.location,
    COUNT(e.emp_id)                                 AS total_employees,
    SUM(CASE WHEN e.status = 'Active' THEN 1 ELSE 0 END)      AS active_count,
    ROUND(AVG(s.amount), 2)                         AS avg_salary,
    SUM(s.amount)                                   AS total_payroll,
    CONCAT(m.first_name, ' ', m.last_name)          AS dept_manager
FROM departments d
LEFT JOIN employees  e ON d.dept_id    = e.dept_id
LEFT JOIN salaries   s ON e.emp_id     = s.emp_id AND s.effective_to IS NULL
LEFT JOIN employees  m ON d.manager_id = m.emp_id
GROUP BY d.dept_id, d.dept_name, d.location, m.first_name, m.last_name;

-- 3.3 Attendance Summary (current month)
CREATE OR REPLACE VIEW vw_attendance_summary AS
SELECT
    e.emp_id,
    CONCAT(e.first_name, ' ', e.last_name)          AS full_name,
    d.dept_name,
    COUNT(*)                                         AS total_days_recorded,
    SUM(a.status = 'Present')                        AS present_days,
    SUM(a.status = 'Absent')                         AS absent_days,
    SUM(a.status = 'Late')                           AS late_days,
    SUM(a.status = 'Half-Day')                       AS half_days,
    ROUND(SUM(a.status = 'Present') / COUNT(*) * 100, 1) AS attendance_rate_pct
FROM employees e
JOIN attendance   a ON e.emp_id  = a.emp_id
JOIN departments  d ON e.dept_id = d.dept_id
WHERE MONTH(a.work_date) = MONTH(CURDATE())
  AND YEAR(a.work_date)  = YEAR(CURDATE())
GROUP BY e.emp_id, full_name, d.dept_name;

-- 3.4 Pending Leaves
CREATE OR REPLACE VIEW vw_pending_leaves AS
SELECT
    l.leave_id,
    CONCAT(e.first_name, ' ', e.last_name)  AS employee,
    d.dept_name,
    l.leave_type,
    l.start_date,
    l.end_date,
    l.days_count,
    l.reason,
    l.created_at                             AS requested_on
FROM leaves l
JOIN employees  e ON l.emp_id  = e.emp_id
JOIN departments d ON e.dept_id = d.dept_id
WHERE l.status = 'Pending'
ORDER BY l.created_at;


-- ────────────────────────────────────────────────────────────
--  4. STORED PROCEDURES
-- ────────────────────────────────────────────────────────────
DELIMITER $$

-- 4.1 Hire a new employee + set initial salary
CREATE PROCEDURE sp_hire_employee(
    IN  p_first_name      VARCHAR(50),
    IN  p_last_name       VARCHAR(50),
    IN  p_email           VARCHAR(150),
    IN  p_phone           VARCHAR(20),
    IN  p_hire_date       DATE,
    IN  p_birth_date      DATE,
    IN  p_gender          ENUM('M','F','Other'),
    IN  p_dept_id         INT,
    IN  p_title_id        INT,
    IN  p_manager_id      INT,
    IN  p_employment_type ENUM('Full-Time','Part-Time','Contract'),
    IN  p_salary          DECIMAL(10,2),
    OUT p_new_emp_id      INT
)
BEGIN
    DECLARE v_min_sal DECIMAL(10,2);
    DECLARE v_max_sal DECIMAL(10,2);

    -- Validate salary against job band
    SELECT min_salary, max_salary
    INTO   v_min_sal, v_max_sal
    FROM   job_titles
    WHERE  title_id = p_title_id;

    IF p_salary < v_min_sal OR p_salary > v_max_sal THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Salary is outside the job band range.';
    END IF;

    INSERT INTO employees
        (first_name, last_name, email, phone, hire_date, birth_date,
         gender, dept_id, title_id, manager_id, employment_type)
    VALUES
        (p_first_name, p_last_name, p_email, p_phone, p_hire_date, p_birth_date,
         p_gender, p_dept_id, p_title_id, p_manager_id, p_employment_type);

    SET p_new_emp_id = LAST_INSERT_ID();

    INSERT INTO salaries (emp_id, amount, effective_from, reason)
    VALUES (p_new_emp_id, p_salary, p_hire_date, 'Initial Hire');

    SELECT p_new_emp_id AS new_employee_id,
           CONCAT(p_first_name,' ',p_last_name) AS name,
           'Hired successfully' AS status;
END$$


-- 4.2 Give a salary raise and close previous record
CREATE PROCEDURE sp_give_raise(
    IN p_emp_id    INT,
    IN p_new_salary DECIMAL(10,2),
    IN p_reason    VARCHAR(200)
)
BEGIN
    DECLARE v_old_salary DECIMAL(10,2);

    SELECT amount INTO v_old_salary
    FROM   salaries
    WHERE  emp_id = p_emp_id AND effective_to IS NULL
    LIMIT 1;

    IF v_old_salary IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'No active salary record found for this employee.';
    END IF;

    -- Close current salary record
    UPDATE salaries
    SET    effective_to = CURDATE() - INTERVAL 1 DAY
    WHERE  emp_id = p_emp_id AND effective_to IS NULL;

    -- Insert new salary
    INSERT INTO salaries (emp_id, amount, effective_from, reason)
    VALUES (p_emp_id, p_new_salary, CURDATE(), p_reason);

    SELECT CONCAT(e.first_name,' ',e.last_name) AS employee,
           v_old_salary    AS old_salary,
           p_new_salary    AS new_salary,
           ROUND((p_new_salary - v_old_salary) / v_old_salary * 100, 2) AS increase_pct
    FROM employees e
    WHERE e.emp_id = p_emp_id;
END$$


-- 4.3 Generate monthly payroll
CREATE PROCEDURE sp_generate_payroll(
    IN p_pay_month DATE    -- pass first day of month e.g. '2024-12-01'
)
BEGIN
    DECLARE done    INT DEFAULT 0;
    DECLARE v_emp   INT;
    DECLARE v_sal   DECIMAL(10,2);
    DECLARE v_count INT DEFAULT 0;

    DECLARE cur CURSOR FOR
        SELECT e.emp_id, s.amount
        FROM   employees e
        JOIN   salaries  s ON e.emp_id = s.emp_id AND s.effective_to IS NULL
        WHERE  e.status = 'Active';

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = 1;

    OPEN cur;
    read_loop: LOOP
        FETCH cur INTO v_emp, v_sal;
        IF done THEN LEAVE read_loop; END IF;

        -- Skip if already generated
        IF NOT EXISTS (
            SELECT 1 FROM payroll
            WHERE emp_id = v_emp AND pay_month = p_pay_month
        ) THEN
            INSERT INTO payroll (emp_id, pay_month, base_salary)
            VALUES (v_emp, p_pay_month, v_sal);
            SET v_count = v_count + 1;
        END IF;
    END LOOP;
    CLOSE cur;

    SELECT v_count AS records_created,
           p_pay_month AS payroll_month,
           'Payroll generated' AS status;
END$$


-- 4.4 Department headcount report
CREATE PROCEDURE sp_dept_headcount_report()
BEGIN
    SELECT
        d.dept_name,
        COUNT(e.emp_id)                                       AS total,
        SUM(e.employment_type = 'Full-Time')                  AS full_time,
        SUM(e.employment_type = 'Part-Time')                  AS part_time,
        SUM(e.employment_type = 'Contract')                   AS contract,
        SUM(e.gender = 'F')                                   AS female,
        SUM(e.gender = 'M')                                   AS male,
        ROUND(AVG(TIMESTAMPDIFF(YEAR,e.hire_date,CURDATE())),1) AS avg_tenure_yrs,
        ROUND(AVG(s.amount),0)                                AS avg_salary
    FROM departments d
    LEFT JOIN employees e ON d.dept_id  = e.dept_id AND e.status = 'Active'
    LEFT JOIN salaries  s ON e.emp_id   = s.emp_id  AND s.effective_to IS NULL
    GROUP BY d.dept_id, d.dept_name
    ORDER BY total DESC;
END$$

DELIMITER ;


-- ────────────────────────────────────────────────────────────
--  5. ANALYTICAL QUERIES
-- ────────────────────────────────────────────────────────────

-- Q1: Employee full profile with current salary
SELECT * FROM vw_employee_profile
ORDER BY dept_name, full_name;


-- Q2: Top 3 highest-paid employees per department (Window Function)
SELECT dept_name, full_name, current_salary, salary_rank
FROM (
    SELECT
        d.dept_name,
        CONCAT(e.first_name,' ',e.last_name)  AS full_name,
        s.amount                               AS current_salary,
        RANK() OVER (
            PARTITION BY d.dept_id
            ORDER BY s.amount DESC
        )                                      AS salary_rank
    FROM employees e
    JOIN departments d ON e.dept_id  = d.dept_id
    JOIN salaries   s  ON e.emp_id   = s.emp_id AND s.effective_to IS NULL
    WHERE e.status = 'Active'
) ranked
WHERE salary_rank <= 3;


-- Q3: Salary history with running total per employee (CTE + Window)
WITH salary_history AS (
    SELECT
        e.emp_id,
        CONCAT(e.first_name,' ',e.last_name) AS full_name,
        s.amount,
        s.effective_from,
        s.effective_to,
        s.reason,
        LAG(s.amount) OVER (PARTITION BY e.emp_id ORDER BY s.effective_from) AS prev_salary
    FROM employees e
    JOIN salaries s ON e.emp_id = s.emp_id
)
SELECT
    full_name,
    amount          AS salary,
    prev_salary,
    ROUND((amount - COALESCE(prev_salary, amount)) / COALESCE(prev_salary, amount) * 100, 2) AS change_pct,
    effective_from,
    COALESCE(CAST(effective_to AS CHAR), 'Current') AS effective_to,
    reason
FROM salary_history
ORDER BY emp_id, effective_from;


-- Q4: Monthly attendance rate per department
SELECT
    d.dept_name,
    DATE_FORMAT(a.work_date, '%Y-%m')                       AS month,
    COUNT(*)                                                 AS total_records,
    ROUND(SUM(a.status = 'Present') / COUNT(*) * 100, 1)    AS present_pct,
    ROUND(SUM(a.status = 'Absent')  / COUNT(*) * 100, 1)    AS absent_pct,
    ROUND(SUM(a.status = 'Late')    / COUNT(*) * 100, 1)    AS late_pct
FROM attendance a
JOIN employees   e ON a.emp_id  = e.emp_id
JOIN departments d ON e.dept_id = d.dept_id
GROUP BY d.dept_id, d.dept_name, month
ORDER BY month, d.dept_name;


-- Q5: Employees who have NEVER taken a leave
SELECT
    CONCAT(e.first_name,' ',e.last_name)  AS full_name,
    d.dept_name,
    e.hire_date,
    TIMESTAMPDIFF(YEAR, e.hire_date, CURDATE()) AS years_service
FROM employees e
JOIN departments d ON e.dept_id = d.dept_id
WHERE e.status = 'Active'
  AND e.emp_id NOT IN (SELECT DISTINCT emp_id FROM leaves)
ORDER BY years_service DESC;


-- Q6: Leave balance analysis per employee
SELECT
    CONCAT(e.first_name,' ',e.last_name)            AS full_name,
    l.leave_type,
    COUNT(*)                                         AS requests,
    SUM(l.days_count)                                AS total_days,
    SUM(CASE WHEN l.status='Approved' THEN l.days_count ELSE 0 END) AS approved_days,
    SUM(CASE WHEN l.status='Pending'  THEN l.days_count ELSE 0 END) AS pending_days
FROM leaves l
JOIN employees e ON l.emp_id = e.emp_id
GROUP BY e.emp_id, full_name, l.leave_type
ORDER BY full_name, l.leave_type;


-- Q7: Performance score trend with moving average
SELECT
    CONCAT(e.first_name,' ',e.last_name)   AS full_name,
    pr.review_period,
    pr.score,
    ROUND(AVG(pr.score) OVER (
        PARTITION BY pr.emp_id
        ORDER BY pr.review_period
        ROWS BETWEEN 1 PRECEDING AND CURRENT ROW
    ), 2)                                   AS moving_avg_2_periods,
    pr.strengths,
    pr.improvements
FROM performance_reviews pr
JOIN employees e ON pr.emp_id = e.emp_id
ORDER BY e.emp_id, pr.review_period;


-- Q8: Payroll cost by department with % of total (CTE)
WITH dept_payroll AS (
    SELECT
        d.dept_name,
        SUM(p.net_pay)  AS dept_total
    FROM payroll p
    JOIN employees   e ON p.emp_id  = e.emp_id
    JOIN departments d ON e.dept_id = d.dept_id
    WHERE p.pay_month = '2024-11-01'
    GROUP BY d.dept_id, d.dept_name
),
total AS (
    SELECT SUM(dept_total) AS grand_total FROM dept_payroll
)
SELECT
    dp.dept_name,
    dp.dept_total,
    ROUND(dp.dept_total / t.grand_total * 100, 2) AS pct_of_total
FROM dept_payroll dp, total t
ORDER BY dp.dept_total DESC;


-- Q9: Identify late arrivals pattern (employees late > 20% of the time)
SELECT
    CONCAT(e.first_name,' ',e.last_name)     AS full_name,
    d.dept_name,
    COUNT(*)                                  AS total_days,
    SUM(a.status = 'Late')                   AS late_days,
    ROUND(SUM(a.status='Late')/COUNT(*)*100,1) AS late_pct,
    SEC_TO_TIME(ROUND(
        AVG(CASE WHEN a.status='Late'
            THEN TIME_TO_SEC(a.check_in) - TIME_TO_SEC('09:00:00')
            ELSE NULL END), 0
    ))                                        AS avg_lateness
FROM attendance a
JOIN employees   e ON a.emp_id  = e.emp_id
JOIN departments d ON e.dept_id = d.dept_id
GROUP BY e.emp_id, full_name, d.dept_name
HAVING late_pct > 20
ORDER BY late_pct DESC;


-- Q10: Headcount growth — new hires per quarter
SELECT
    YEAR(hire_date)                                     AS hire_year,
    CONCAT('Q', QUARTER(hire_date))                     AS quarter,
    COUNT(*)                                            AS new_hires,
    SUM(COUNT(*)) OVER (ORDER BY YEAR(hire_date),
                                 QUARTER(hire_date))    AS cumulative_headcount
FROM employees
GROUP BY hire_year, quarter
ORDER BY hire_year, quarter;


-- ────────────────────────────────────────────────────────────
--  6. SAMPLE PROCEDURE CALLS
-- ────────────────────────────────────────────────────────────

-- Hire a new employee
CALL sp_hire_employee(
    'Layla','Sherif','layla.sherif@company.com','01012345678',
    CURDATE(), '2000-03-15', 'F', 1, 1, 2, 'Full-Time', 5500, @new_id
);
SELECT @new_id AS hired_emp_id;

-- Give a raise
CALL sp_give_raise(5, 8000, 'Outstanding Performance 2024');

-- Generate December payroll
CALL sp_generate_payroll('2024-12-01');

-- Run headcount report
CALL sp_dept_headcount_report();
