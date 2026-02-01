----------CREATE STATEMENTS----------

CREATE TABLE UNIVERSITY (
    Uni_name VARCHAR(100) NOT NULL,
    Rector VARCHAR(40) NOT NULL,
    Rector_Start_Date DATE NOT NULL,
    City VARCHAR(20) NOT NULL,
    Type VARCHAR(10) NOT NULL,
    PRIMARY KEY (Uni_name)
);

CREATE TABLE FACULTY (
    Faculty_id INTEGER PRIMARY KEY AUTOINCREMENT,
    Uni_name VARCHAR(20) NOT NULL,	
    Faculty_name VARCHAR(30) NOT NULL,   
    FOREIGN KEY (Uni_name) REFERENCES UNIVERSITY(Uni_name)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

CREATE TABLE DEPARTMENT (
    Dept_code INTEGER PRIMARY KEY AUTOINCREMENT,
    Faculty_id INTEGER NOT NULL,
    Department_name VARCHAR(50) NOT NULL,
    FOREIGN KEY (Faculty_id) REFERENCES FACULTY(Faculty_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

CREATE TABLE INSTRUCTOR (
    Instructor_id INTEGER PRIMARY KEY AUTOINCREMENT,
    Working_dept INTEGER,
    Full_name VARCHAR(30) NOT NULL,
    Title VARCHAR(20) NOT NULL,
    Research_Area VARCHAR(30) NOT NULL,
    FOREIGN KEY (Working_dept) REFERENCES DEPARTMENT(Dept_code)
        ON DELETE SET NULL
        ON UPDATE CASCADE
);

CREATE TABLE DEAN (
    Instructor_id INTEGER NOT NULL,
    Faculty_id INTEGER UNIQUE NOT NULL,
    Start_date DATE NOT NULL,
    PRIMARY KEY (Instructor_id, Faculty_id),
    FOREIGN KEY (Instructor_id) REFERENCES INSTRUCTOR(Instructor_id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    FOREIGN KEY (Faculty_id) REFERENCES FACULTY(Faculty_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

CREATE TABLE CHAIR (
    Instructor_id INTEGER NOT NULL,
    Dept_code INTEGER UNIQUE NOT NULL,
    Start_date DATE NOT NULL,
    PRIMARY KEY (Instructor_id, Dept_code),
    FOREIGN KEY (Instructor_id) REFERENCES INSTRUCTOR(Instructor_id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    FOREIGN KEY (Dept_code) REFERENCES DEPARTMENT(Dept_code)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

CREATE TABLE COURSE (
    Course_id INTEGER PRIMARY KEY AUTOINCREMENT,
    Course_code VARCHAR(10),
    Course_name VARCHAR(50) NOT NULL,
    ECTS TINYINT NOT NULL,
    Dept_code INTEGER NOT NULL,
    Course_type VARCHAR(10),
    Is_Theoretical BOOLEAN,
    Is_Practical BOOLEAN,
    CHECK (Is_Theoretical = 1 OR Is_Practical = 1),
    CHECK (Course_type IN ('Mandatory', 'Elective')),
    FOREIGN KEY (Dept_code) REFERENCES DEPARTMENT(Dept_code)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

CREATE TABLE SECTION (
    Section_id INTEGER NOT NULL,
    Course_id INTEGER NOT NULL,
    Instructor_id INTEGER NOT NULL,
    Day TEXT CHECK (Day IN ('Monday','Tuesday','Wednesday','Thursday','Friday')),
    Course_time TEXT CHECK (Course_time LIKE '__:__'),
    Room_Building TEXT,
    Room_code VARCHAR(10),
    Year TINYINT NOT NULL CHECK (Year BETWEEN 1 AND 6),
    Term VARCHAR(10) NOT NULL CHECK (Term IN ('Fall','Spring')),
    PRIMARY KEY (Course_id, Section_id),
    FOREIGN KEY (Instructor_id) REFERENCES INSTRUCTOR(Instructor_id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    FOREIGN KEY (Course_id) REFERENCES COURSE(Course_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

CREATE TABLE PREREQUISITE (
    Main_Course_id INTEGER,
    Prereq_Course_id INTEGER,
    PRIMARY KEY (Main_Course_id, Prereq_Course_id),
    FOREIGN KEY (Main_Course_id) REFERENCES COURSE(Course_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    FOREIGN KEY (Prereq_Course_id) REFERENCES COURSE(Course_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

CREATE TABLE CO_REQUISITE (
    Course_A INTEGER,
    Course_B INTEGER,
    PRIMARY KEY (Course_A, Course_B),
    FOREIGN KEY (Course_A) REFERENCES COURSE(Course_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    FOREIGN KEY (Course_B) REFERENCES COURSE(Course_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

CREATE TABLE DESCRIPTION (
    Description_id INTEGER AUTO_INCREMENT,
    Course_id INTEGER,
    Goal TEXT,
    Teaching_Methods TEXT,
    Language TEXT,
    Assesment_Methods TEXT,
    PRIMARY KEY (Description_id),
    FOREIGN KEY (Course_id) REFERENCES COURSE(Course_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

CREATE TABLE COURSE_CONTENTS (
    Description_id INTEGER,
    Content TEXT,
    PRIMARY KEY (Description_id, Content),
    FOREIGN KEY (Description_id) REFERENCES DESCRIPTION(Description_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

CREATE TABLE LEARNING_OUTCOMES (
    Description_id INTEGER,
    Learning_Outcome TEXT,
    PRIMARY KEY (Description_id, Learning_Outcome),
    FOREIGN KEY (Description_id) REFERENCES DESCRIPTION(Description_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

CREATE TABLE COURSE_EQUIVALANCE (
    A_Course_id INTEGER,
    B_Course_id INTEGER,
    PRIMARY KEY (A_Course_id, B_Course_id),
    FOREIGN KEY (A_Course_id) REFERENCES COURSE(Course_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    FOREIGN KEY (B_Course_id) REFERENCES COURSE(Course_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- Prevent inserting the reverse of an existing course equivalence
CREATE TRIGGER trg_prevent_reverse_equivalence
BEFORE INSERT ON COURSE_EQUIVALANCE
FOR EACH ROW
BEGIN
    SELECT CASE
        WHEN EXISTS (
            SELECT 1
            FROM COURSE_EQUIVALANCE
            WHERE A_Course_id = NEW.B_Course_id
              AND B_Course_id = NEW.A_Course_id
        )
        THEN RAISE(ABORT, 'Reverse course equivalence already exists')
    END;
END;

-- Prevent inserting the reverse of an existing co-requisite pair
CREATE TRIGGER trg_prevent_reverse_corequisite
BEFORE INSERT ON CO_REQUISITE
FOR EACH ROW
BEGIN
    SELECT CASE
        WHEN EXISTS (
            SELECT 1
            FROM CO_REQUISITE
            WHERE Course_A = NEW.Course_B
              AND Course_B = NEW.Course_A
        )
        THEN RAISE(ABORT, 'Reverse co-requisite pair already exists')
    END;
END;

-- Prevent assigning the same instructor to two courses at the same day and time
CREATE TRIGGER trg_instructor_conflict
BEFORE INSERT ON SECTION
FOR EACH ROW
BEGIN
    SELECT CASE
        WHEN EXISTS (
            SELECT 1 FROM SECTION
            WHERE Instructor_id = NEW.Instructor_id
              AND Day = NEW.Day
              AND Course_time = NEW.Course_time
        )
        THEN RAISE(ABORT, 'Instructor time conflict')
    END;
END;

-- Prevent assigning the same room at the same time within the same university
CREATE TRIGGER trg_room_conflict_university
BEFORE INSERT ON SECTION
FOR EACH ROW
BEGIN
    SELECT CASE
        WHEN EXISTS (
            SELECT 1
            FROM SECTION S
            JOIN COURSE C ON S.Course_id = C.Course_id
            JOIN DEPARTMENT D ON C.Dept_code = D.Dept_code
            JOIN FACULTY F ON D.Faculty_id = F.Faculty_id
            JOIN UNIVERSITY U ON F.Uni_name = U.Uni_name

            JOIN COURSE C2 ON NEW.Course_id = C2.Course_id
            JOIN DEPARTMENT D2 ON C2.Dept_code = D2.Dept_code
            JOIN FACULTY F2 ON D2.Faculty_id = F2.Faculty_id
            JOIN UNIVERSITY U2 ON F2.Uni_name = U2.Uni_name

            WHERE S.Day = NEW.Day
              AND S.Course_time = NEW.Course_time
              AND S.Room_code = NEW.Room_code
              AND S.Room_Building = NEW.Room_Building
              AND U.Uni_name = U2.Uni_name
        )
        THEN RAISE(ABORT, 'Room conflict in the same university')
    END;
END;

-- Prevent a course from being its own prerequisite
CREATE TRIGGER trg_no_self_prereq
BEFORE INSERT ON PREREQUISITE
FOR EACH ROW
BEGIN
    SELECT CASE
        WHEN NEW.Main_Course_id = NEW.Prereq_Course_id
        THEN RAISE(ABORT, 'Course cannot be its own prerequisite')
    END;
END;

-- Prevent cyclic prerequisites (e.g., A requires B and B requires A)
CREATE TRIGGER trg_no_cyclic_prereq
BEFORE INSERT ON PREREQUISITE
FOR EACH ROW
BEGIN
    SELECT CASE
        WHEN EXISTS (
            SELECT 1 FROM PREREQUISITE
            WHERE Main_Course_id = NEW.Prereq_Course_id
              AND Prereq_Course_id = NEW.Main_Course_id
        )
        THEN RAISE(ABORT, 'Cyclic prerequisite detected')
    END;
END;

-- INSERT: Add a new university
INSERT INTO UNIVERSITY (Uni_name, Rector, Rector_Start_Date, City, Type) 
VALUES ('Ankara Bilim Üniversitesi', 'Prof. Dr. Yavuz Demir', '2020-04-17', 'Ankara', 'Vakıf');

-- UPDATE: Update rector name
UPDATE UNIVERSITY 
SET Rector = 'Prof. Dr. Ahmet Yılmaz' 
WHERE Uni_name = 'Ankara Bilim Üniversitesi';

-- DELETE: Delete the university
DELETE FROM UNIVERSITY 
WHERE Uni_name = 'Ankara Bilim Üniversitesi';

-- INSERT: Add a new instructor (Working_dept must exist)
INSERT INTO INSTRUCTOR (Working_dept, Full_name, Title, Research_Area) 
VALUES (1, 'Ali Veli', 'Dr. Öğr. Üyesi', 'Artificial Intelligence');

-- UPDATE: Update instructor title
UPDATE INSTRUCTOR 
SET Title = 'Assoc. Prof. Dr.' 
WHERE Full_name = 'Ali Veli';

-- DELETE: Delete instructor
DELETE FROM INSTRUCTOR 
WHERE Full_name = 'Ali Veli';

-- INSERT: Add a new course
INSERT INTO COURSE (Course_code, Course_name, ECTS, Dept_code, Course_type, Is_Theoretical, Is_Practical) 
VALUES ('ENG101', 'Advanced English', 4, 1, 'Mandatory', 1, 0);

-- UPDATE: Update ECTS credits
UPDATE COURSE 
SET ECTS = 5 
WHERE Course_code = 'ENG101';

-- DELETE: Delete the course
DELETE FROM COURSE 
WHERE Course_code = 'ENG101';



-- =========================
-- SELECT STATEMENTS
-- =========================

-- Courses and the departments they belong to
SELECT 
    C.Course_name,
    D.Department_name
FROM COURSE C
JOIN DEPARTMENT D ON C.Dept_code = D.Dept_code;

-- Instructors and their working departments
SELECT 
    I.Full_name,
    D.Department_name
FROM INSTRUCTOR I
JOIN DEPARTMENT D ON I.Working_dept = D.Dept_code;

-- Courses taught by each instructor with schedule information
SELECT
    I.Full_name,
    C.Course_name,
    S.Day,
    S.Course_time
FROM SECTION S
JOIN INSTRUCTOR I ON S.Instructor_id = I.Instructor_id
JOIN COURSE C ON S.Course_id = C.Course_id;

-- Courses offered by each university
SELECT
    U.Uni_name,
    C.Course_name
FROM COURSE C
JOIN DEPARTMENT D ON C.Dept_code = D.Dept_code
JOIN FACULTY F ON D.Faculty_id = F.Faculty_id
JOIN UNIVERSITY U ON F.Uni_name = U.Uni_name;

-- Theoretical vs practical course distribution per university
SELECT
    U.Uni_name,
    SUM(CASE WHEN C.Is_Theoretical = 1 THEN 1 ELSE 0 END) AS Theoretical_Count,
    SUM(CASE WHEN C.Is_Practical = 1 THEN 1 ELSE 0 END) AS Practical_Count
FROM COURSE C
JOIN DEPARTMENT D ON C.Dept_code = D.Dept_code
JOIN FACULTY F ON D.Faculty_id = F.Faculty_id
JOIN UNIVERSITY U ON F.Uni_name = U.Uni_name
GROUP BY U.Uni_name;

-- =========================
-- SELECT STATEMENTS WITH ACADEMIC INSIGHTS
-- =========================

-- Recursive query to list all prerequisites of a given course
WITH RECURSIVE PrereqTree(
    Main_Course_Id,
    Prerequisite_Id,
    Main_Course_Name,
    Prerequisite_Course_Name
) AS (

    -- Step 1: Direct prerequisites of the selected course
    SELECT 
        P.Main_Course_id,
        P.Prereq_Course_id,
        C1.Course_name AS Main_Course_Name,
        C2.Course_name AS Prerequisite_Course_Name
    FROM PREREQUISITE P
    JOIN COURSE C1 ON P.Main_Course_id = C1.Course_id
    JOIN COURSE C2 ON P.Prereq_Course_id = C2.Course_id
    WHERE P.Main_Course_id = 13  -- selected course ID

    UNION ALL

    -- Step 2: Prerequisites of prerequisites (recursive step)
    SELECT 
        P.Main_Course_id,
        P.Prereq_Course_id,
        PT.Prerequisite_Course_Name AS Main_Course_Name,
        C.Course_name AS Prerequisite_Course_Name
    FROM PREREQUISITE P
    JOIN COURSE C ON P.Prereq_Course_id = C.Course_id
    JOIN PrereqTree PT 
        ON P.Main_Course_id = PT.Prerequisite_Id
)

SELECT 
    Main_Course_Name, 
    Prerequisite_Course_Name 
FROM PrereqTree;

-- Curriculum intensity of departments
SELECT
    D.Department_name,
    COUNT(DISTINCT C.Course_id) AS Total_Courses,
    COUNT(S.Section_id) AS Total_Sections
FROM DEPARTMENT D
LEFT JOIN COURSE C ON D.Dept_code = C.Dept_code
LEFT JOIN SECTION S ON C.Course_id = S.Course_id
GROUP BY D.Department_name;

-- Teaching load analysis per instructor
SELECT
    I.Full_name,
    COUNT(S.Section_id) AS Section_Count
FROM INSTRUCTOR I
LEFT JOIN SECTION S ON I.Instructor_id = S.Instructor_id
GROUP BY I.Full_name;

-- University-level teaching approach (theoretical vs practical)
SELECT
    U.Uni_name,
    SUM(CASE WHEN C.Is_Theoretical = 1 THEN 1 ELSE 0 END) AS Theoretical_Courses,
    SUM(CASE WHEN C.Is_Practical = 1 THEN 1 ELSE 0 END) AS Practical_Courses
FROM COURSE C
JOIN DEPARTMENT D ON C.Dept_code = D.Dept_code
JOIN FACULTY F ON D.Faculty_id = F.Faculty_id
JOIN UNIVERSITY U ON F.Uni_name = U.Uni_name
GROUP BY U.Uni_name;

-- Building and room usage efficiency
SELECT 
    Room_Building, 
    COUNT(*) AS Classes_Scheduled
FROM SECTION
WHERE Room_Building IS NOT NULL
GROUP BY Room_Building
ORDER BY Classes_Scheduled DESC;

-- =========================
-- TRIGGER TESTS
-- =========================

-- 1. Instructor Time Conflict Test

-- Step 1: Assign an instructor to a course on Monday at 09:00 (Expected: Success)
INSERT INTO SECTION 
(Section_id, Course_id, Instructor_id, Day, Course_time, Room_Building, Room_code, Year, Term)
VALUES 
(101, 1, 150, 'Monday', '09:00', 'Engineering', 'Z-01', 2, 'Fall');

-- Step 2: Assign the same instructor at the same day and time (Expected: Error)
-- Expected error: "Instructor time conflict"
INSERT INTO SECTION 
(Section_id, Course_id, Instructor_id, Day, Course_time, Room_Building, Room_code, Year, Term)
VALUES 
(102, 2, 150, 'Monday', '09:00', 'Engineering', 'Z-05', 3, 'Fall');

-- Cleanup
DELETE FROM SECTION
WHERE Section_id = 101;

-- 2. Room Conflict Test

-- Step 1: Assign a course to room Z-10 on Monday at 10:00 (Expected: Success)
INSERT INTO SECTION 
(Section_id, Course_id, Instructor_id, Day, Course_time, Room_Building, Room_code, Year, Term)
VALUES 
(201, 1, 2, 'Monday', '10:00', 'Science Faculty', 'Z-10', 1, 'Fall');

-- Step 2: Assign another course to the same room at the same time (Expected: Error)
-- Expected error: "Room conflict in the same university"
INSERT INTO SECTION 
(Section_id, Course_id, Instructor_id, Day, Course_time, Room_Building, Room_code, Year, Term)
VALUES 
(202, 2, 3, 'Monday', '10:00', 'Science Faculty', 'Z-10', 1, 'Fall');

-- Cleanup
DELETE FROM SECTION
WHERE Section_id = 201;

-- 3. Reverse Co-requisite Prevention Test

-- Step 1: Insert a valid co-requisite pair
INSERT INTO CO_REQUISITE (Course_A, Course_B) 
VALUES (50, 51);

-- Step 2: Attempt to insert the reverse pair (Expected: Error)
-- Expected error: "Reverse co-requisite pair already exists"
INSERT INTO CO_REQUISITE (Course_A, Course_B) 
VALUES (51, 50);

-- Cleanup
DELETE FROM CO_REQUISITE
WHERE Course_A = 50 AND Course_B = 51;

-- 4. Reverse Course Equivalence Prevention Test

-- Step 1: Insert a valid equivalence pair
INSERT INTO COURSE_EQUIVALANCE (A_Course_id, B_Course_id) 
VALUES (3, 4);

-- Step 2: Attempt to insert the reverse equivalence (Expected: Error)
-- Expected error: "Reverse course equivalence already exists"
INSERT INTO COURSE_EQUIVALANCE (A_Course_id, B_Course_id) 
VALUES (4, 3);

-- Cleanup
DELETE FROM COURSE_EQUIVALANCE
WHERE A_Course_id = 3 AND B_Course_id = 4;

-- 5. Cyclic Prerequisite Prevention Test

-- Step 1: Make Course 51 a prerequisite for Course 50
INSERT INTO PREREQUISITE (Main_Course_id, Prereq_Course_id) 
VALUES (50, 51);

-- Step 2: Attempt to create a cycle (Expected: Error)
-- Expected error: "Cyclic prerequisite detected"
INSERT INTO PREREQUISITE (Main_Course_id, Prereq_Course_id) 
VALUES (51, 50);

-- Cleanup
DELETE FROM PREREQUISITE
WHERE Main_Course_id = 51 AND Prereq_Course_id = 50;

-- 6. Self-Prerequisite Prevention Test

-- Attempt to assign a course as its own prerequisite (Expected: Error)
-- Expected error: "Course cannot be its own prerequisite"
INSERT INTO PREREQUISITE (Main_Course_id, Prereq_Course_id) 
VALUES (5, 5);

-------------------EXTRA SELECT STATEMENTS-------------------------

-- Distribution of courses with prerequisite chains by faculty
SELECT
    F.Faculty_name,
    COUNT(DISTINCT P.Main_Course_id) AS Courses_With_Prerequisites
FROM PREREQUISITE P
JOIN COURSE C ON P.Main_Course_id = C.Course_id
JOIN DEPARTMENT D ON C.Dept_code = D.Dept_code
JOIN FACULTY F ON D.Faculty_id = F.Faculty_id
GROUP BY F.Faculty_name;

-- Course-to-instructor ratio in departments
SELECT
    D.Department_name,
    COUNT(DISTINCT C.Course_id) AS Total_Courses,
    COUNT(DISTINCT I.Instructor_id) AS Total_Instructors,
    ROUND(
        CAST(COUNT(DISTINCT C.Course_id) AS FLOAT) /
        NULLIF(COUNT(DISTINCT I.Instructor_id), 0),
        2
    ) AS Course_Per_Instructor
FROM DEPARTMENT D
LEFT JOIN COURSE C ON D.Dept_code = C.Dept_code
LEFT JOIN INSTRUCTOR I ON D.Dept_code = I.Working_dept
GROUP BY D.Department_name;

-- Distribution of courses by day of the week
SELECT
    S.Day,
    COUNT(*) AS Total_Sections
FROM SECTION S
GROUP BY S.Day
ORDER BY Total_Sections DESC;

-- Academic administrators who also teach courses
SELECT DISTINCT
    I.Full_name,
    'Dean' AS Role
FROM DEAN D
JOIN INSTRUCTOR I ON D.Instructor_id = I.Instructor_id
JOIN SECTION S ON I.Instructor_id = S.Instructor_id

UNION

SELECT DISTINCT
    I.Full_name,
    'Chair' AS Role
FROM CHAIR C
JOIN INSTRUCTOR I ON C.Instructor_id = I.Instructor_id
JOIN SECTION S ON I.Instructor_id = S.Instructor_id;

-- Course distribution by undergraduate year
SELECT
    S.Year,
    COUNT(DISTINCT C.Course_id) AS Total_Courses
FROM SECTION S
JOIN COURSE C ON S.Course_id = C.Course_id
GROUP BY S.Year
ORDER BY S.Year;

-- Number of courses that have equivalent courses
SELECT
    COUNT(DISTINCT A_Course_id) AS Courses_With_Equivalence
FROM COURSE_EQUIVALANCE;

-- Course diversity in faculties (by course type)
SELECT
    F.Faculty_name,
    C.Course_type,
    COUNT(*) AS Course_Count
FROM COURSE C
JOIN DEPARTMENT D ON C.Dept_code = D.Dept_code
JOIN FACULTY F ON D.Faculty_id = F.Faculty_id
GROUP BY F.Faculty_name, C.Course_type
ORDER BY F.Faculty_name;

-- Distribution of instructional languages across universities
SELECT 
    U.Uni_name,
    d.Language,
    COUNT(*) AS Course_Count
FROM DESCRIPTION d
JOIN COURSE C ON d.Course_id = C.Course_id
JOIN DEPARTMENT Dpt ON C.Dept_code = Dpt.Dept_code
JOIN FACULTY F ON Dpt.Faculty_id = F.Faculty_id
JOIN UNIVERSITY U ON F.Uni_name = U.Uni_name
GROUP BY U.Uni_name, d.Language
ORDER BY U.Uni_name, Course_Count DESC;

-- Courses assessed using project-based evaluation
SELECT 
    d.Course_id,
    d.Assesment_Methods
FROM DESCRIPTION d
WHERE d.Assesment_Methods LIKE '%Project%';

-- Courses with weak curriculum descriptions
SELECT 
    d.Course_id,
    LENGTH(d.Goal) AS Goal_Length
FROM DESCRIPTION d
WHERE LENGTH(d.Goal) < 50;

--This query calculates the number of equivalent courses between each unique pair of universities, ensuring that each university pair is counted only once by eliminating symmetric duplicates.
SELECT
    Uni_A,
    Uni_B,
    COUNT(*) AS Equivalent_Course_Count
FROM (
    SELECT
        CASE 
            WHEN U1.Uni_name < U2.Uni_name THEN U1.Uni_name
            ELSE U2.Uni_name
        END AS Uni_A,
        CASE 
            WHEN U1.Uni_name < U2.Uni_name THEN U2.Uni_name
            ELSE U1.Uni_name
        END AS Uni_B
    FROM COURSE_EQUIVALANCE CE

    JOIN COURSE C1 ON CE.A_Course_id = C1.Course_id
    JOIN DEPARTMENT D1 ON C1.Dept_code = D1.Dept_code
    JOIN FACULTY F1 ON D1.Faculty_id = F1.Faculty_id
    JOIN UNIVERSITY U1 ON F1.Uni_name = U1.Uni_name

    JOIN COURSE C2 ON CE.B_Course_id = C2.Course_id
    JOIN DEPARTMENT D2 ON C2.Dept_code = D2.Dept_code
    JOIN FACULTY F2 ON D2.Faculty_id = F2.Faculty_id
    JOIN UNIVERSITY U2 ON F2.Uni_name = U2.Uni_name

    -- exclude same-university equivalences
    WHERE U1.Uni_name <> U2.Uni_name
)
GROUP BY Uni_A, Uni_B
ORDER BY Equivalent_Course_Count DESC;


