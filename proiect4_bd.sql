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
