const http = require('http');
const fs = require('node:fs');
const path = require('node:path');
const mysql = require('mysql2/promise');

const envPath = path.join(__dirname, '.env');
if (fs.existsSync(envPath)) {
  process.loadEnvFile(envPath);
}

const PORT = Number(process.env.PORT || 3000);
const DB_HOST = process.env.DB_HOST || 'localhost';
const DB_LOCAL = ['localhost', '127.0.0.1', '::1'].includes(DB_HOST);

const pool = mysql.createPool({
  host: DB_HOST,
  port: Number(process.env.DB_PORT || 3306),
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '',
  database: process.env.DB_NAME || 'jocuri_db',
  dateStrings: true,     
  decimalNumbers: true,  
  connectionLimit: 5,

  allowPublicKeyRetrieval: DB_LOCAL,
  ssl: process.env.DB_SSL ? {} : undefined,
});

const RAPOARTE = {
  f: { titlu: 'f) Jocuri jucate si incheiate intre 01.01.2010 si 01.04.2010', vedere: 'v_f_jocuri_2010' },
  g: { titlu: 'g) Cel mai bun jucator de sah', vedere: 'v_g_cel_mai_bun_sah' },
  h: { titlu: 'h) Jucatorul care a participat la cele mai multe jocuri', vedere: 'v_h_cele_mai_multe_jocuri' },
  i: { titlu: 'i) Jocurile fiecarui jucator', vedere: 'v_i_jucuri_pe_jucator' },
  j: { titlu: 'j) Cel mai bun jucator pe categorii de varsta', vedere: 'v_j_cel_mai_bun_pe_varsta' },
};

const CONSTRANGERI = {
  ck_jucatori_nume: 'Numele nu poate fi gol',
  ck_jucatori_date: 'Data inscrierii nu poate fi inainte de data nasterii',
  ck_jocuri_id: 'Id-ul jocului nu poate depasi 1 000 000 000',
  ck_jocuri_doi_jucatori: 'Un joc se joaca intre doi jucatori diferiti',
  ck_jocuri_nr_partide: 'Numarul de partide trebuie sa fie intre 1 si 100',
  ck_jocuri_partide_jucate: 'Nu se pot juca mai multe partide decat are jocul',
  ck_jocuri_scor: 'Scorurile nu pot depasi numarul de partide jucate',
  ck_jocuri_date: 'Data de sfarsit nu poate fi inainte de data de inceput',
  ck_jocuri_invingator: 'Invingatorul trebuie sa fie unul dintre cei doi jucatori',
  ck_jocuri_neterminat: 'Un joc neterminat nu poate avea invingator',
};

function mesajEroare(err) {
  if (err.sqlState === '45000') return err.sqlMessage;                // SIGNAL din proceduri si triggeri
  if (err.errno === 3819) {                                            // CHECK incalcat
    const nume = /'([^']+)'/.exec(err.sqlMessage || '');
    return (nume && CONSTRANGERI[nume[1]]) || err.sqlMessage;
  }
  if (err.code === 'ER_DUP_ENTRY') return 'Exista deja un jucator cu acest nume';
  if (err.code === 'ER_DATA_TOO_LONG') return 'Numele poate avea cel mult 30 de caractere';
  if (err.code === 'ER_TRUNCATED_WRONG_VALUE') return 'Data invalida';
  if (['ECONNREFUSED', 'ER_ACCESS_DENIED_ERROR', 'ER_BAD_DB_ERROR'].includes(err.code)) {
    return 'Nu ma pot conecta la MySQL (' + err.code + '). Verificati parola si ca ati rulat baza_de_date.sql.';
  }
  return err.sqlMessage || err.message;
}

class EroareCerere extends Error {}

 async function listaJucatori() {
  const [randuri] = await pool.query(`
    SELECT p.id_jucator, p.nume, p.data_nasterii, p.data_inscrierii,
           TIMESTAMPDIFF(YEAR, p.data_nasterii, CURDATE()) AS varsta,
           COUNT(v.id_joc) AS nr_jocuri,
           SUM(CASE WHEN v.invingator = p.id_jucator THEN 1 ELSE 0 END) AS victorii
    FROM jucatori p
    LEFT JOIN v_participari v ON v.id_jucator = p.id_jucator
    GROUP BY p.id_jucator, p.nume, p.data_nasterii, p.data_inscrierii
    ORDER BY p.nume`);
  return randuri;
}
async function adaugaJucator(date) {
  const nume = String(date.nume || '').trim();
  if (!nume) throw new EroareCerere('Completati numele');
  if (!date.data_nasterii) throw new EroareCerere('Completati data nasterii');
  const [rez] = await pool.query(
    `INSERT INTO jucatori (nume, data_nasterii, data_inscrierii)
     VALUES (?, ?, COALESCE(?, CURRENT_DATE))`,
    [nume, date.data_nasterii, date.data_inscrierii || null]);
  return { id_jucator: rez.insertId, mesaj: 'Jucatorul ' + nume + ' a fost adaugat' };
}

async function listaTipuri() {
  const [randuri] = await pool.query('SELECT tip_joc FROM tipuri_joc ORDER BY tip_joc');
  return randuri.map((r) => r.tip_joc);
}
async function creeazaJoc(date) {
  const [rez] = await pool.query('CALL creeaza_joc(?, ?, ?, ?)',
    [date.tip_joc, date.nume1, date.nume2, Number(date.nr_partide)]);
  const id = rez[0][0].id_joc;
  return { id_joc: id, mesaj: 'Jocul ' + id + ' a fost creat' };
}
async function inregistreazaPartida(idJoc, date) {
  const castigator = Number(date.castigator);   
  if (![0, 1, 2].includes(castigator)) throw new EroareCerere('Rezultat invalid');
  const [rez] = await pool.query(`
    UPDATE jocuri
    SET scor_jucator1 = scor_jucator1 + ?,
        scor_jucator2 = scor_jucator2 + ?,
        nr_partide_jucate = nr_partide_jucate + 1
    WHERE id_joc = ? AND data_sfarsit_joc IS NULL AND nr_partide_jucate < nr_partide`,
    [castigator === 1 ? 1 : 0, castigator === 2 ? 1 : 0, idJoc]);
  if (rez.affectedRows === 0) throw new EroareCerere('Jocul nu exista sau s-a incheiat deja');

  const [[joc]] = await pool.query(`
    SELECT j.nr_partide, j.nr_partide_jucate, j.scor_jucator1, j.scor_jucator2,
           j.data_sfarsit_joc, w.nume AS invingator
    FROM jocuri j LEFT JOIN jucatori w ON w.id_jucator = j.invingator
    WHERE j.id_joc = ?`, [idJoc]);
  const scor = joc.scor_jucator1 + '-' + joc.scor_jucator2;
  if (joc.data_sfarsit_joc) {
    return { incheiat: true, mesaj: 'Jocul ' + idJoc + ' s-a incheiat (' + scor + '). ' +
      (joc.invingator ? 'Castiga ' + joc.invingator + '.' : 'Egalitate, fara invingator.') };
  }
  return { incheiat: false, mesaj: 'Partida inregistrata: ' + scor + ' (' +
    joc.nr_partide_jucate + ' din ' + joc.nr_partide + ')' };
}



const server = http.createServer(async (req, res) => {
  const url = new URL(req.url, 'http://localhost');
  const cale = url.pathname;
  try {
    let rezultat;
    if (req.method === 'GET' && cale === '/') return trimite(res, 200, 'text/html', PAGINA);
    if (cale === '/favicon.ico') { res.writeHead(204); return res.end(); }
    else if (req.method === 'GET' && cale === '/api/jucatori') rezultat = await listaJucatori();
    else if (req.method === 'POST' && cale === '/api/jucatori') rezultat = await adaugaJucator(await citesteJson(req));
    else if (req.method === 'GET' && cale === '/api/tipuri') rezultat = await listaTipuri();
    else if (req.method === 'GET' && cale === '/api/jocuri') rezultat = await listaJocuri();
    else if (req.method === 'POST' && cale === '/api/jocuri') rezultat = await creeazaJoc(await citesteJson(req));
    else if (req.method === 'POST' && /^\/api\/jocuri\/\d+\/partida$/.test(cale)) {
      rezultat = await inregistreazaPartida(Number(cale.split('/')[3]), await citesteJson(req));
    }
    else if (req.method === 'GET' && cale === '/api/rapoarte') {
      rezultat = Object.entries(RAPOARTE).map(([cheie, r]) => ({ cheie, titlu: r.titlu }));
    }
    else if (req.method === 'GET' && /^\/api\/rapoarte\/[a-z]$/.test(cale)) rezultat = await raport(cale.slice(-1));
    else return trimite(res, 404, 'application/json', JSON.stringify({ eroare: 'Nu exista' }));
    trimite(res, 200, 'application/json', JSON.stringify(rezultat));
  } catch (err) {
    const cod = err instanceof EroareCerere || err.sqlState ? 400 : 500;
    if (cod === 500) console.error(err);
    trimite(res, cod, 'application/json', JSON.stringify({ eroare: mesajEroare(err) }));
  }
});