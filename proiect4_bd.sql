SET NAMES utf8mb4;
DROP DATABASE IF EXISTS jocuri_db;
CREATE DATABASE jocuri_db CHARACTER SET utf8mb4;
USE jocuri_db;

CREATE TABLE tipuri_joc (
    tip_joc VARCHAR(20) NOT NULL,
    CONSTRAINT pk_tipuri_joc PRIMARY KEY (tip_joc)
);

CREATE TABLE jucatori (
    id_jucator      INT UNSIGNED NOT NULL AUTO_INCREMENT,
    nume            VARCHAR(30)  NOT NULL,
    data_nasterii   DATE         NOT NULL,
    data_inscrierii DATE         NOT NULL DEFAULT (CURRENT_DATE),
    CONSTRAINT pk_jucatori        PRIMARY KEY (id_jucator),
    CONSTRAINT uq_jucatori_nume   UNIQUE (nume),
    CONSTRAINT ck_jucatori_nume   CHECK (CHAR_LENGTH(TRIM(nume)) > 0),
    CONSTRAINT ck_jucatori_date   CHECK (data_inscrierii >= data_nasterii)
);

CREATE TABLE jocuri (
    id_joc            INT UNSIGNED     NOT NULL,
    tip_joc           VARCHAR(20)      NOT NULL,
    jucator1          INT UNSIGNED     NOT NULL,
    jucator2          INT UNSIGNED     NOT NULL,
    nr_partide        TINYINT UNSIGNED NOT NULL,
    nr_partide_jucate TINYINT UNSIGNED NOT NULL DEFAULT 0,
    data_inceput_joc  DATETIME         NOT NULL,
    data_sfarsit_joc  DATETIME         NULL,
    scor_jucator1     TINYINT UNSIGNED NOT NULL DEFAULT 0,
    scor_jucator2     TINYINT UNSIGNED NOT NULL DEFAULT 0,
    invingator        INT UNSIGNED     NULL,
    CONSTRAINT pk_jocuri               PRIMARY KEY (id_joc),
    CONSTRAINT fk_jocuri_tip           FOREIGN KEY (tip_joc)    REFERENCES tipuri_joc (tip_joc),
    CONSTRAINT fk_jocuri_jucator1      FOREIGN KEY (jucator1)   REFERENCES jucatori (id_jucator),
    CONSTRAINT fk_jocuri_jucator2      FOREIGN KEY (jucator2)   REFERENCES jucatori (id_jucator),
    CONSTRAINT fk_jocuri_invingator    FOREIGN KEY (invingator) REFERENCES jucatori (id_jucator),
    CONSTRAINT ck_jocuri_id            CHECK (id_joc BETWEEN 1 AND 1000000000),
    CONSTRAINT ck_jocuri_doi_jucatori  CHECK (jucator1 <> jucator2),
    CONSTRAINT ck_jocuri_nr_partide    CHECK (nr_partide BETWEEN 1 AND 100),
    CONSTRAINT ck_jocuri_partide_jucate CHECK (nr_partide_jucate <= nr_partide),
    CONSTRAINT ck_jocuri_scor          CHECK (scor_jucator1 + scor_jucator2 <= nr_partide_jucate),
    CONSTRAINT ck_jocuri_date          CHECK (data_sfarsit_joc IS NULL OR data_sfarsit_joc >= data_inceput_joc),
    CONSTRAINT ck_jocuri_invingator    CHECK (invingator IS NULL OR invingator IN (jucator1, jucator2)),
    CONSTRAINT ck_jocuri_neterminat    CHECK (data_sfarsit_joc IS NOT NULL OR invingator IS NULL)
);

CREATE INDEX ix_jocuri_jucator1   ON jocuri (jucator1);
CREATE INDEX ix_jocuri_jucator2   ON jocuri (jucator2);
CREATE INDEX ix_jocuri_tip_inceput ON jocuri (tip_joc, data_inceput_joc);

INSERT INTO tipuri_joc (tip_joc) VALUES ('sah'), ('table');

INSERT INTO jucatori (id_jucator, nume, data_nasterii, data_inscrierii) VALUES
    ( 1, 'Andrei Popescu',   '1990-03-14', '2008-05-10'),   -- 18-40
    ( 2, 'Mihai Ionescu',    '1985-07-22', '2008-06-01'),   -- 40-50
    ( 3, 'Elena Dumitru',    '1972-11-05', '2009-01-15'),   -- >50
    ( 4, 'Radu Stan',        '1960-02-28', '2009-02-20'),   -- >50
    ( 5, 'Ioana Marin',      '1995-09-30', '2009-09-01'),   -- 18-40
    ( 6, 'Cristian Matei',   '1980-04-12', '2009-10-10'),   -- 40-50
    ( 7, 'Ana Georgescu',    '2001-06-18', '2019-03-03'),   -- 18-40
    ( 8, 'Vlad Constantin',  '2010-03-25', '2021-05-05'),   -- 10-18
    ( 9, 'Maria Toma',       '2012-08-08', '2022-09-01'),   -- 10-18
    (10, 'David Lungu',      '2017-04-02', '2024-01-10'),   -- <10
    (11, 'Sofia Barbu',      '2019-10-20', '2025-02-14'),   -- <10
    (12, 'Gheorghe Pavel',   '1950-12-01', '2009-03-01'),   -- >50
    (13, 'Bogdan Nistor',    '1977-05-15', '2023-06-06');   -- 40-50

INSERT INTO jocuri (id_joc, tip_joc, jucator1, jucator2, nr_partide, nr_partide_jucate,
                    data_inceput_joc, data_sfarsit_joc, scor_jucator1, scor_jucator2) VALUES

    ( 1, 'sah',   1,  2, 5, 5, '2009-12-10 18:00', '2009-12-10 21:30', 3, 1),

    ( 2, 'sah',   1,  3, 3, 3, '2010-01-12 17:00', '2010-01-12 19:15', 2, 1),
    ( 3, 'table', 2,  4, 5, 5, '2010-01-20 18:30', '2010-01-20 20:00', 3, 2),
    ( 4, 'sah',   2,  5, 3, 3, '2010-02-03 16:00', '2010-02-03 19:40', 1, 2),
    ( 5, 'table', 3,  6, 7, 7, '2010-02-14 10:00', '2010-02-14 12:45', 4, 3),
    ( 6, 'sah',   1,  6, 5, 5, '2010-03-01 18:00', '2010-03-02 01:30', 3, 1), 
    ( 7, 'table', 2, 12, 3, 3, '2010-03-20 09:00', '2010-03-20 10:10', 1, 2),
    ( 8, 'sah',   2,  3, 5, 5, '2010-03-31 20:00', '2010-04-01 02:00', 2, 3),  
    (11, 'table', 6, 12, 3, 3, '2010-02-20 11:00', '2010-02-20 12:30', 2, 1),
    ( 9, 'sah',   5,  1, 3, 3, '2010-04-05 18:00', '2010-04-05 20:30', 1, 2),
    (10, 'table', 4,  2, 5, 5, '2009-12-30 19:00', '2010-01-05 21:00', 2, 3),
    (12, 'sah',   1,  7, 5, 5, '2025-03-10 18:00', '2025-03-10 22:00', 3, 2),
    (13, 'sah',   8,  9, 3, 3, '2025-05-17 10:00', '2025-05-17 12:00', 2, 1),
    (14, 'table', 9,  8, 3, 3, '2025-06-01 15:00', '2025-06-01 16:00', 2, 1),
    (15, 'sah',  10, 11, 3, 3, '2026-02-07 11:00', '2026-02-07 12:00', 2, 1),
    (16, 'table',11, 10, 3, 3, '2026-03-14 11:00', '2026-03-14 11:40', 1, 2),
    (17, 'sah',  13,  2, 5, 5, '2025-09-09 19:00', '2025-09-09 23:00', 1, 3),  
    (18, 'sah',   8,  1, 3, 3, '2026-01-20 17:00', '2026-01-20 18:30', 0, 3),
    (19, 'table', 3,  4, 5, 5, '2025-11-11 18:00', '2025-11-11 20:00', 3, 2),
    (23, 'sah',   4, 12, 3, 3, '2025-04-04 10:00', '2025-04-04 13:00', 1, 1), 
    (20, 'sah',   2,  7, 5, 4, '2026-11-28 18:00', NULL, 2, 2),   
    (21, 'table',13,  6, 7, 2, '2026-11-30 19:00', NULL, 1, 1),
    (22, 'sah',   9, 10, 3, 0, '2026-12-01 10:00', NULL, 0, 0);

ALTER TABLE jucatori AUTO_INCREMENT = 14;

DELIMITER //

CREATE PROCEDURE verifica_date_jucator(IN p_data_nasterii DATE, IN p_data_inscrierii DATE)
BEGIN
    IF p_data_nasterii > CURDATE() THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Data nasterii nu poate fi mai mare decat data curenta';
    END IF;
    IF p_data_inscrierii > CURDATE() THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Data inscrierii nu poate fi mai mare decat data curenta';
    END IF;
END//

CREATE TRIGGER trg_jucatori_verifica_ins
BEFORE INSERT ON jucatori
FOR EACH ROW
BEGIN
    CALL verifica_date_jucator(NEW.data_nasterii, NEW.data_inscrierii);
END//
CREATE TRIGGER trg_jucatori_verifica_upd
BEFORE UPDATE ON jucatori
FOR EACH ROW
BEGIN
    CALL verifica_date_jucator(NEW.data_nasterii, NEW.data_inscrierii);
END//
CREATE FUNCTION calculeaza_invingator(p_jucator1 INT UNSIGNED, p_jucator2 INT UNSIGNED,
                                      p_scor1 INT, p_scor2 INT)
RETURNS INT UNSIGNED
DETERMINISTIC NO SQL
BEGIN
    RETURN CASE
        WHEN p_scor1 > p_scor2 THEN p_jucator1
        WHEN p_scor2 > p_scor1 THEN p_jucator2
        ELSE NULL                                   -- egalitate: fara invingator
    END;
END//

CREATE TRIGGER trg_jocuri_final_upd
BEFORE UPDATE ON jocuri
FOR EACH ROW
BEGIN
    IF NEW.nr_partide_jucate = NEW.nr_partide THEN
        SET NEW.invingator = calculeaza_invingator(NEW.jucator1, NEW.jucator2,
                                                   NEW.scor_jucator1, NEW.scor_jucator2);
        SET NEW.data_sfarsit_joc = COALESCE(NEW.data_sfarsit_joc, NOW());
    END IF;
END//
CREATE TRIGGER trg_jocuri_final_ins
BEFORE INSERT ON jocuri
FOR EACH ROW
BEGIN
    IF NEW.nr_partide_jucate = NEW.nr_partide THEN
        SET NEW.invingator = calculeaza_invingator(NEW.jucator1, NEW.jucator2,
                                                   NEW.scor_jucator1, NEW.scor_jucator2);
        SET NEW.data_sfarsit_joc = COALESCE(NEW.data_sfarsit_joc, NOW());
    END IF;
END//

CREATE PROCEDURE creeaza_joc(IN p_tip_joc    VARCHAR(20),
                             IN p_nume1      VARCHAR(30),
                             IN p_nume2      VARCHAR(30),
                             IN p_nr_partide INT)
BEGIN
    DECLARE v_jucator1 INT UNSIGNED;
    DECLARE v_jucator2 INT UNSIGNED;
    DECLARE v_id_joc   INT UNSIGNED;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_nr_partide IS NULL OR p_nr_partide < 1 OR p_nr_partide > 100 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Numarul de partide trebuie sa fie intre 1 si 100';
    END IF;
    IF MOD(p_nr_partide, 2) = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Numarul de partide trebuie sa fie impar';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM tipuri_joc WHERE tip_joc = p_tip_joc) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tipul de joc nu exista';
    END IF;

    SET v_jucator1 = (SELECT id_jucator FROM jucatori WHERE nume = p_nume1);
    SET v_jucator2 = (SELECT id_jucator FROM jucatori WHERE nume = p_nume2);

    IF v_jucator1 IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Jucatorul 1 nu exista';
    END IF;
    IF v_jucator2 IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Jucatorul 2 nu exista';
    END IF;
    IF v_jucator1 = v_jucator2 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Un joc se joaca intre doi jucatori diferiti';
    END IF;

    START TRANSACTION;
       
        SELECT COALESCE(MAX(id_joc), 0) + 1 INTO v_id_joc FROM jocuri FOR UPDATE;

        INSERT INTO jocuri (id_joc, tip_joc, jucator1, jucator2, nr_partide,
                            nr_partide_jucate, data_inceput_joc, data_sfarsit_joc,
                            scor_jucator1, scor_jucator2, invingator)
        VALUES (v_id_joc, p_tip_joc, v_jucator1, v_jucator2, p_nr_partide,
                0, NOW(), NULL, 0, 0, NULL);
    COMMIT;

    SELECT v_id_joc AS id_joc;
END//

DELIMITER ;

CREATE VIEW v_participari AS
SELECT id_joc, tip_joc, jucator1 AS id_jucator, scor_jucator1 AS partide_castigate,
       data_inceput_joc, data_sfarsit_joc, invingator
FROM jocuri
UNION ALL
SELECT id_joc, tip_joc, jucator2 AS id_jucator, scor_jucator2 AS partide_castigate,
       data_inceput_joc, data_sfarsit_joc, invingator
FROM jocuri;


CREATE VIEW v_f_jocuri_2010 AS
SELECT j.id_joc                AS `Id Joc`,
       j.tip_joc               AS `Tip Joc`,
       j.nr_partide            AS `Nr. Partide`,
       j.data_inceput_joc      AS `Data Inceput_joc`,
       j.data_sfarsit_joc      AS `Data Sfarsit_joc`,
       ROUND(TIMESTAMPDIFF(MINUTE, j.data_inceput_joc, j.data_sfarsit_joc) / 60, 2)
                               AS `Durata Joc (ore)`,
       COALESCE(w.nume, 'egalitate') AS `Invingator`
FROM jocuri j
LEFT JOIN jucatori w ON w.id_jucator = j.invingator
WHERE j.data_inceput_joc >= '2010-01-01'
  AND j.data_sfarsit_joc IS NOT NULL
  AND j.data_sfarsit_joc <  '2010-04-02'
ORDER BY j.tip_joc, j.data_inceput_joc;
-- =====================================================================
CREATE VIEW v_g_cel_mai_bun_sah AS
SELECT nume AS `Jucator`, jocuri_castigate AS `Jocuri castigate`,
       partide_castigate AS `Partide castigate`, jocuri_jucate AS `Jocuri de sah jucate`
FROM (
    SELECT p.nume,
           SUM(CASE WHEN v.invingator = v.id_jucator THEN 1 ELSE 0 END) AS jocuri_castigate,
           SUM(v.partide_castigate) AS partide_castigate,
           COUNT(*) AS jocuri_jucate,
           RANK() OVER (ORDER BY SUM(CASE WHEN v.invingator = v.id_jucator THEN 1 ELSE 0 END) DESC,
                                 SUM(v.partide_castigate) DESC) AS loc
    FROM v_participari v
    JOIN jucatori p ON p.id_jucator = v.id_jucator
    WHERE v.tip_joc = 'sah'
    GROUP BY p.id_jucator, p.nume
) t
WHERE loc = 1 AND jocuri_castigate > 0;
CREATE VIEW v_h_cele_mai_multe_jocuri AS
SELECT nume AS `Jucator`, nr_jocuri AS `Numar jocuri`
FROM (
    SELECT p.nume, COUNT(*) AS nr_jocuri,
           RANK() OVER (ORDER BY COUNT(*) DESC) AS loc
    FROM v_participari v
    JOIN jucatori p ON p.id_jucator = v.id_jucator
    GROUP BY p.id_jucator, p.nume
) t
WHERE loc = 1;
CREATE VIEW v_i_jocuri_pe_jucator AS
SELECT p.nume             AS `Nume`,
       v.id_joc           AS `Id Joc`,
       v.tip_joc          AS `Tip Joc`,
       v.data_inceput_joc AS `Data_inceput_joc`,
       v.data_sfarsit_joc AS `Data_sfarsit_joc`,
       CASE WHEN v.invingator = p.id_jucator THEN 'da' ELSE 'nu' END AS `Castigator`
FROM jucatori p
JOIN v_participari v ON v.id_jucator = p.id_jucator
ORDER BY p.nume, v.data_inceput_joc;


CREATE VIEW v_j_cel_mai_bun_pe_varsta AS
SELECT categorie AS `Categorie varsta`, nume AS `Jucator`, varsta AS `Varsta`,
       jocuri_castigate AS `Jocuri castigate`, partide_castigate AS `Partide castigate`
FROM (
    SELECT c.*,
           RANK() OVER (PARTITION BY c.categorie
                        ORDER BY c.jocuri_castigate DESC, c.partide_castigate DESC) AS loc
    FROM (
        SELECT p.id_jucator, p.nume,
               TIMESTAMPDIFF(YEAR, p.data_nasterii, CURDATE()) AS varsta,
               CASE
                   WHEN TIMESTAMPDIFF(YEAR, p.data_nasterii, CURDATE()) < 10  THEN '<10'
                   WHEN TIMESTAMPDIFF(YEAR, p.data_nasterii, CURDATE()) < 18  THEN '10-18'
                   WHEN TIMESTAMPDIFF(YEAR, p.data_nasterii, CURDATE()) < 40  THEN '18-40'
                   WHEN TIMESTAMPDIFF(YEAR, p.data_nasterii, CURDATE()) <= 50 THEN '40-50'
                   ELSE '>50'
               END AS categorie,
               CASE
                   WHEN TIMESTAMPDIFF(YEAR, p.data_nasterii, CURDATE()) < 10  THEN 1
                   WHEN TIMESTAMPDIFF(YEAR, p.data_nasterii, CURDATE()) < 18  THEN 2
                   WHEN TIMESTAMPDIFF(YEAR, p.data_nasterii, CURDATE()) < 40  THEN 3
                   WHEN TIMESTAMPDIFF(YEAR, p.data_nasterii, CURDATE()) <= 50 THEN 4
                   ELSE 5
               END AS ordine,
               SUM(CASE WHEN v.invingator = p.id_jucator THEN 1 ELSE 0 END) AS jocuri_castigate,
               SUM(v.partide_castigate) AS partide_castigate
        FROM jucatori p
        JOIN v_participari v ON v.id_jucator = p.id_jucator
        GROUP BY p.id_jucator, p.nume, p.data_nasterii
    ) c
) r
WHERE loc = 1 AND jocuri_castigate > 0
ORDER BY ordine, nume;


SELECT * FROM v_f_jocuri_2010;
SELECT * FROM v_g_cel_mai_bun_sah;
SELECT * FROM v_h_cele_mai_multe_jocuri;