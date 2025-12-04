CREATE DATABASE EducationPortalDB
USE EducationPortalDB

-- TABLE'ler --
CREATE TABLE Faculties (
    Id INT IDENTITY PRIMARY KEY,
    FacultyName NVARCHAR(100) NOT NULL
);

CREATE TABLE Groups (
    Id INT IDENTITY PRIMARY KEY,
    GroupName NVARCHAR(50) NOT NULL,
    FacultyId INT NOT NULL FOREIGN KEY REFERENCES Faculties(Id)
);

CREATE TABLE Students (
    Id INT IDENTITY PRIMARY KEY,
    FullName NVARCHAR(100) NOT NULL,
    FacultyId INT NOT NULL FOREIGN KEY REFERENCES Faculties(Id),
    GroupId INT NOT NULL FOREIGN KEY REFERENCES Groups(Id)
);

CREATE TABLE Exams (
    Id INT IDENTITY PRIMARY KEY,
    StudentId INT NOT NULL FOREIGN KEY REFERENCES Students(Id),
    Score INT CHECK (Score BETWEEN 0 AND 100)
);

CREATE TABLE Users (
    Id INT IDENTITY PRIMARY KEY,
    UserName NVARCHAR(50) UNIQUE NOT NULL,
    Password NVARCHAR(100) NOT NULL,
    FullName NVARCHAR(100)
);

CREATE TABLE UserLogs (
    LogId INT IDENTITY PRIMARY KEY,
    UserId INT,
    Action NVARCHAR(100),
    ActionDate DATETIME DEFAULT GETDATE()
);

-- ====================================================================================
-- INSERT melumatlar --
INSERT INTO Faculties(FacultyName)
VALUES ('IT'), ('Economics'), ('Engineering');

INSERT INTO Groups(GroupName, FacultyId)
VALUES ('IT-101',1), ('IT-102',1),
       ('EC-201',2), ('EC-202',2),
       ('EN-301',3), ('EN-302',3);

INSERT INTO Students(FullName, FacultyId, GroupId)
VALUES 
('Elvin Məmmədov',1,1),
('Aysel Hüseynova',1,1),
('Murad Quliyev',1,2),
('Rəvan Səlimov',2,3),
('Nərgiz Əliyeva',2,4),
('Kamran Rüstəmov',2,4),
('Leyla Kərimova',3,5),
('Rəşad İsmayılov',3,6),
('Sevinc Xəlilova',3,5),
('Orxan Məmmədli',1,2);

INSERT INTO Exams(StudentId, Score)
VALUES
(1,85),(2,78),(3,92),
(4,66),(5,73),(6,88),
(7,95),(8,59),(9,91),
(10,82);

-- ====================================================================================
--  1. Login üçün procedure yaratmaq (UserName & Password) – Username unikal olmalıdır,  
--  Əgər cədvəldə əvvəlcədən istifadəçinin daxil etdiyi username mövcuddursa, bu  
--  zaman bildiriş çıxarılsın.  
CREATE PROCEDURE SP_Login
    @UserName NVARCHAR(50),
    @Password NVARCHAR(100)
AS
BEGIN
    IF EXISTS(SELECT 1 FROM Users WHERE UserName = @UserName)
    BEGIN
        SELECT 'Username artıq mövcuddur!' AS Message;
        RETURN;
    END

    INSERT INTO Users(UserName, Password)
    VALUES(@UserName, @Password);

    SELECT 'Uğurla qeydiyyatdan keçdiniz!' AS Message;
END

--  2. Password Reset üçün procedure  
CREATE PROCEDURE SP_ResetPassword
    @UserName NVARCHAR(50),
    @NewPassword NVARCHAR(100)
AS
BEGIN
    IF NOT EXISTS(SELECT 1 FROM Users WHERE UserName = @UserName)
    BEGIN
        SELECT 'Belə istifadəçi yoxdur!' AS Message;
        RETURN;
    END

    UPDATE Users
    SET Password = @NewPassword
    WHERE UserName = @UserName;

    SELECT 'Şifrə uğurla yeniləndi!' AS Message;
END

--  3. Tələbənin imtahan nəticəsinin yoxlanılması  
CREATE PROCEDURE SP_CheckStudentScore
    @StudentId INT
AS
BEGIN
    SELECT 
        StudentId,
        Score,
        CASE 
            WHEN Score >= 51 THEN 'Keçdi'
            ELSE 'Kəsildi'
        END AS Result
    FROM Exams
    WHERE StudentId = @StudentId;
END

--  4. User cədvəli üçün log cədvəlinin yaradılması  
CREATE TRIGGER TR_UserInsertLog
ON Users
AFTER INSERT
AS
BEGIN
    INSERT INTO UserLogs(UserId, Action)
    SELECT Id, 'User Created' 
    FROM inserted;
END

--  5. Concat funksiyasının alternativinin yaradılması  
CREATE FUNCTION FN_MyConcat(@A NVARCHAR(100), @B NVARCHAR(100))
RETURNS NVARCHAR(200)
AS
BEGIN
    RETURN @A + ' ' + @B;
END

--  6. İşçinin aldığı maaşa görə vergi dəyərini hesablayan funksiyanın yaradılması 
--  0–1000 AZN → 5%
--  1000+ → 10%
CREATE FUNCTION FN_Tax(@Salary DECIMAL(10,2))
RETURNS DECIMAL(10,2)
AS
BEGIN
    DECLARE @Tax DECIMAL(10,2);

    IF @Salary <= 1000
        SET @Tax = @Salary * 0.05;
    ELSE
        SET @Tax = @Salary * 0.10;

    RETURN @Tax;
END

--  7. Ən yüksək bal toplayan 3-cü tələbənin məlumatlarını göstərmək  
SELECT TOP 1 *
FROM (
        SELECT *, ROW_NUMBER() OVER(ORDER BY Score DESC) AS rn
        FROM Exams
     ) X
WHERE rn = 3;

--  8. Hər fakültədən ən yüksək bal toplayan 3-cü tələbənin məlumatlarını göstərmək  
SELECT *
FROM (
    SELECT 
        s.Id AS StudentId,
        s.FullName,
        f.FacultyName,
        e.Score,
        ROW_NUMBER() OVER(PARTITION BY s.FacultyId ORDER BY e.Score DESC) AS rn
    FROM Students s
    JOIN Exams e ON e.StudentId = s.Id
    JOIN Faculties f ON f.Id = s.FacultyId
) X
WHERE rn = 3;