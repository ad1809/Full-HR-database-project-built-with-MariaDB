# Full-HR-database-project-built-with-MariaDB
# HR Analytics & Employee Management System

A SQL database project that simulates a real-world Human Resources (HR) management system.

The goal of this project was to practice database design, relationships, constraints, indexing, and business reporting using SQL.

## Features

- Employee management
- Department structure
- Job titles and salary ranges
- Salary history tracking
- Attendance management
- Leave requests
- Performance reviews
- Payroll processing
- Manager-employee hierarchy

---

## Database Structure

The project contains the following tables:

| Table | Purpose |
|---------|---------|
| departments | Company departments |
| job_titles | Available job roles |
| employees | Employee information |
| salaries | Salary history |
| attendance | Daily attendance records |
| leaves | Leave requests and approvals |
| performance_reviews | Employee evaluations |
| payroll | Monthly payroll records |

---

## Skills Demonstrated

### Database Design
- Primary Keys
- Foreign Keys
- Self-referencing relationships
- Constraints
- Generated columns

### SQL Concepts
- Joins
- Aggregations
- Filtering
- Subqueries
- Reporting queries
- Indexing

### Business Analysis
The database can answer questions such as:

- Which department has the highest payroll cost?
- Which employees have the best performance scores?
- Who has the most approved leave days?
- What is the average salary per department?
- Which employees report to a specific manager?

---

## Sample Analytics Queries

### Average Salary by Department

```sql
SELECT
    d.dept_name,
    ROUND(AVG(s.amount),2) AS avg_salary
FROM employees e
JOIN departments d
    ON e.dept_id = d.dept_id
JOIN salaries s
    ON e.emp_id = s.emp_id
WHERE s.effective_to IS NULL
GROUP BY d.dept_name;
