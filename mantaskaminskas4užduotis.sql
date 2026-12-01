-- Mantas Kaminskas, 4 užduotis
-- MS SQL Server. DB: RRT (dėstytojo)
-- Prieš paleidžiant: failas mobilieji-telefonai.txt turi būti C:\sql\ (žr. 9 punktą)
-- Failą galima leisti kelis kartus: kiekvienas žingsnis patikrina, ar jau atliktas.
-- Po kiekvieno žingsnio: Messages skiltyje PRINT pranešimas, Results skiltyje SELECT su rezultatu.

USE RRT;
GO

-- 1. Abonentas: atributas nuolaida DECIMAL(3,2) NOT NULL, numatytoji reikšmė 0,00
IF COL_LENGTH('Abonentas', 'nuolaida') IS NULL
BEGIN
    ALTER TABLE Abonentas
        ADD nuolaida DECIMAL(3,2) NOT NULL
            CONSTRAINT DF_Abonentas_nuolaida DEFAULT 0.00;
    PRINT '1. Abonentas: pridėtas stulpelis nuolaida';
END
ELSE
    PRINT '1. Abonentas: stulpelis nuolaida jau yra';
GO

SELECT '1. Abonentas.nuolaida' AS zingsnis,
       COLUMN_NAME, DATA_TYPE, NUMERIC_PRECISION, NUMERIC_SCALE, IS_NULLABLE, COLUMN_DEFAULT
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'Abonentas' AND COLUMN_NAME = 'nuolaida';
GO

-- 2. Asmuo: atributas elPastas VARCHAR(50) NULL
IF COL_LENGTH('Asmuo', 'elPastas') IS NULL
BEGIN
    ALTER TABLE Asmuo
        ADD elPastas VARCHAR(50) NULL;
    PRINT '2. Asmuo: pridėtas stulpelis elPastas';
END
ELSE
    PRINT '2. Asmuo: stulpelis elPastas jau yra';
GO

SELECT '2. Asmuo.elPastas' AS zingsnis,
       COLUMN_NAME, DATA_TYPE, CHARACTER_MAXIMUM_LENGTH, IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'Asmuo' AND COLUMN_NAME = 'elPastas';
GO

-- 3. Lentelė Domenas (domenoID su IDENTITY)
IF OBJECT_ID('Domenas', 'U') IS NULL
BEGIN
    CREATE TABLE Domenas (
        domenoID    INT IDENTITY(1,1) PRIMARY KEY,
        pavadinimas VARCHAR(15)
    );
    PRINT '3. Sukurta lentelė Domenas';
END
ELSE
    PRINT '3. Lentelė Domenas jau yra';
GO

SELECT '3. Domenas struktūra' AS zingsnis,
       COLUMN_NAME, DATA_TYPE, CHARACTER_MAXIMUM_LENGTH,
       COLUMNPROPERTY(OBJECT_ID('Domenas'), COLUMN_NAME, 'IsIdentity') AS yra_identity
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'Domenas';
GO

-- 4. Domenų įrašai (domenoID užsipildo automatiškai); įterpiami tik tie, kurių dar nėra
INSERT INTO Domenas (pavadinimas)
SELECT v.pavadinimas
FROM (VALUES ('gmail.com'), ('yahoo.com'), ('hotmail.com'), ('eif.viko.lt')) AS v(pavadinimas)
WHERE NOT EXISTS (SELECT 1 FROM Domenas d WHERE d.pavadinimas = v.pavadinimas);
PRINT '4. Įterpta naujų domenų: ' + CAST(@@ROWCOUNT AS VARCHAR(10));
GO

-- 4a. Jei domenų dublikatų atsirado ankstesniais paleidimais, paliekamas tik mažiausias ID
DELETE d
FROM Domenas d
WHERE d.domenoID > (SELECT MIN(d2.domenoID) FROM Domenas d2 WHERE d2.pavadinimas = d.pavadinimas);
PRINT '4a. Ištrinta domenų dublikatų: ' + CAST(@@ROWCOUNT AS VARCHAR(10));
GO

SELECT '4. Domenas įrašai' AS zingsnis, * FROM Domenas;
GO

-- 5. El. paštas kiekvienam asmeniui: vardas.pavarde@domenas, domenas parenkamas atsitiktinai
--    CROSS APPLY su ORDER BY NEWID() kiekvienam asmeniui atskirai išrenka atsitiktinį domeną.
--    Sąlyga d.domenoID > -a.asmensID visada teisinga, bet susieja paieškos užklausą su konkrečiu
--    asmeniu, kad SQL Server neparinktų vieno domeno visiems.
UPDATE a
SET a.elPastas = LOWER(a.vardas + '.' + a.pavarde + '@' + d.pavadinimas)
FROM Asmuo a
CROSS APPLY (
    SELECT TOP 1 d.pavadinimas
    FROM Domenas d
    WHERE d.domenoID > -a.asmensID
    ORDER BY NEWID()
) d;
PRINT '5. Atnaujinta asmenų el. paštų: ' + CAST(@@ROWCOUNT AS VARCHAR(10));
GO

SELECT TOP 10 '5. Asmuo el. paštai' AS zingsnis, asmensID, vardas, pavarde, elPastas
FROM Asmuo
ORDER BY asmensID;

SELECT '5. El. paštai pagal domeną' AS zingsnis,
       SUBSTRING(elPastas, CHARINDEX('@', elPastas) + 1, 50) AS domenas,
       COUNT(*) AS asmenu
FROM Asmuo
GROUP BY SUBSTRING(elPastas, CHARINDEX('@', elPastas) + 1, 50);
GO

-- 6. Lentelė Mob_telefonas
--    mobTelID su IDENTITY: .txt faile šis stulpelis tuščias, ID sugeneruojami automatiškai
IF OBJECT_ID('Mob_telefonas', 'U') IS NULL
BEGIN
    CREATE TABLE Mob_telefonas (
        mobTelID    INT IDENTITY(1,1) PRIMARY KEY,
        gamintojas  VARCHAR(15),
        modelis     VARCHAR(30),
        kaina       FLOAT,
        [kaina/men] FLOAT
    );
    PRINT '6. Sukurta lentelė Mob_telefonas';
END
ELSE
    PRINT '6. Lentelė Mob_telefonas jau yra';
GO

SELECT '6. Mob_telefonas struktūra' AS zingsnis,
       COLUMN_NAME, DATA_TYPE, CHARACTER_MAXIMUM_LENGTH
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'Mob_telefonas';
GO

-- 7. Abonentas: atributas mobTelID (NULL, nes ne visi abonentai įsigyja telefoną)
IF COL_LENGTH('Abonentas', 'mobTelID') IS NULL
BEGIN
    ALTER TABLE Abonentas
        ADD mobTelID INT NULL;
    PRINT '7. Abonentas: pridėtas stulpelis mobTelID';
END
ELSE
    PRINT '7. Abonentas: stulpelis mobTelID jau yra';
GO

SELECT '7. Abonentas.mobTelID' AS zingsnis,
       COLUMN_NAME, DATA_TYPE, IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'Abonentas' AND COLUMN_NAME = 'mobTelID';
GO

-- 8. Išorinis raktas Abonentas.mobTelID -> Mob_telefonas.mobTelID
IF OBJECT_ID('FK_Abonentas_Mob_telefonas', 'F') IS NULL
BEGIN
    ALTER TABLE Abonentas
        ADD CONSTRAINT FK_Abonentas_Mob_telefonas
            FOREIGN KEY (mobTelID) REFERENCES Mob_telefonas(mobTelID);
    PRINT '8. Sukurtas išorinis raktas FK_Abonentas_Mob_telefonas';
END
ELSE
    PRINT '8. Išorinis raktas FK_Abonentas_Mob_telefonas jau yra';
GO

SELECT '8. Išorinis raktas' AS zingsnis,
       fk.name                                   AS rakto_pavadinimas,
       OBJECT_NAME(fk.parent_object_id)          AS lentele,
       OBJECT_NAME(fk.referenced_object_id)      AS nurodo_i
FROM sys.foreign_keys fk
WHERE fk.name = 'FK_Abonentas_Mob_telefonas';
GO

-- 9. Mob_telefonas užpildymas iš .txt failo (BULK INSERT), tik jei lentelė dar tuščia
--    FIRSTROW = 2           -> praleidžia antraštės eilutę
--    ROWTERMINATOR = '0x0a' -> faile eilutės baigiasi LF (Unix formatas)
--    Tuščias mobTelID stulpelis ignoruojamas, nes jis IDENTITY
IF NOT EXISTS (SELECT 1 FROM Mob_telefonas)
BEGIN
    BULK INSERT Mob_telefonas
    FROM 'C:\sql\mobilieji-telefonai.txt'
    WITH (
        FIRSTROW        = 2,
        FIELDTERMINATOR = ',',
        ROWTERMINATOR   = '0x0a',
        TABLOCK
    );
    PRINT '9. Iš failo įkelta telefonų: ' + CAST(@@ROWCOUNT AS VARCHAR(10));
END
ELSE
    PRINT '9. Mob_telefonas jau užpildyta, BULK INSERT praleistas';
GO

-- 9a. Jei telefonų dublikatų atsirado ankstesniais paleidimais, paliekamas tik mažiausias ID
--     (pirma atjungiami abonentai, kad išorinis raktas leistų ištrinti)
UPDATE ab
SET ab.mobTelID = NULL
FROM Abonentas ab
JOIN Mob_telefonas m ON m.mobTelID = ab.mobTelID
WHERE m.mobTelID > (SELECT MIN(m2.mobTelID) FROM Mob_telefonas m2
                    WHERE m2.gamintojas = m.gamintojas AND m2.modelis = m.modelis);

DELETE m
FROM Mob_telefonas m
WHERE m.mobTelID > (SELECT MIN(m2.mobTelID) FROM Mob_telefonas m2
                    WHERE m2.gamintojas = m.gamintojas AND m2.modelis = m.modelis);
PRINT '9a. Ištrinta telefonų dublikatų: ' + CAST(@@ROWCOUNT AS VARCHAR(10));
GO

SELECT '9. Mob_telefonas įrašai' AS zingsnis, * FROM Mob_telefonas;
GO

-- 10. Telefoną gauna abonentai, kurių sutarties pabaiga neapibrėžta (NULL);
--     kiekvienam parenkamas atsitiktinis telefonas
UPDATE ab
SET ab.mobTelID = t.mobTelID
FROM Abonentas ab
CROSS APPLY (
    SELECT TOP 1 m.mobTelID
    FROM Mob_telefonas m
    WHERE m.mobTelID > -ab.abonentoID
    ORDER BY NEWID()
) t
WHERE ab.sutartiesPabaiga IS NULL;
PRINT '10. Telefonas priskirtas abonentų: ' + CAST(@@ROWCOUNT AS VARCHAR(10));
GO

SELECT '10. Abonentai pagal telefoną' AS zingsnis,
       CASE WHEN sutartiesPabaiga IS NULL THEN 'pabaiga neapibrėžta' ELSE 'pabaiga nurodyta' END AS sutartis,
       COUNT(*)        AS abonentu,
       COUNT(mobTelID) AS su_telefonu
FROM Abonentas
GROUP BY CASE WHEN sutartiesPabaiga IS NULL THEN 'pabaiga neapibrėžta' ELSE 'pabaiga nurodyta' END;

SELECT '10. Telefonų pasiskirstymas' AS zingsnis,
       m.gamintojas, m.modelis, COUNT(*) AS abonentu
FROM Abonentas ab
JOIN Mob_telefonas m ON m.mobTelID = ab.mobTelID
GROUP BY m.gamintojas, m.modelis
ORDER BY abonentu DESC;

SELECT TOP 10 '10. Abonentų pavyzdys' AS zingsnis,
       ab.abonentoID, ab.sutartiesPabaiga, ab.nuolaida, m.gamintojas, m.modelis
FROM Abonentas ab
LEFT JOIN Mob_telefonas m ON m.mobTelID = ab.mobTelID
WHERE ab.sutartiesPabaiga IS NULL
ORDER BY NEWID();
GO