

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
  f: { titlu: 'f) Jocuri jucate și încheiate între 01.01.2010 și 01.04.2010', vedere: 'v_f_jocuri_2010' },
  g: { titlu: 'g) Cel mai bun jucător de șah', vedere: 'v_g_cel_mai_bun_sah' },
  h: { titlu: 'h) Jucătorul care a participat la cele mai multe jocuri', vedere: 'v_h_cele_mai_multe_jocuri' },
  i: { titlu: 'i) Jocurile fiecărui jucător', vedere: 'v_i_jocuri_pe_jucator' },
  j: { titlu: 'j) Cel mai bun jucător pe categorii de vârstă', vedere: 'v_j_cel_mai_bun_pe_varsta' },
};

const CONSTRANGERI = {
  ck_jucatori_nume: 'Numele nu poate fi gol',
  ck_jucatori_date: 'Data înscrierii nu poate fi înainte de data nașterii',
  ck_jocuri_id: 'Id-ul jocului nu poate depăși 1 000 000 000',
  ck_jocuri_doi_jucatori: 'Un joc se joacă între doi jucători diferiți',
  ck_jocuri_nr_partide: 'Numărul de partide trebuie să fie între 1 și 100',
  ck_jocuri_partide_jucate: 'Nu se pot juca mai multe partide decât are jocul',
  ck_jocuri_scor: 'Scorurile nu pot depăși numărul de partide jucate',
  ck_jocuri_date: 'Data de sfârșit nu poate fi înainte de data de început',
  ck_jocuri_invingator: 'Învingătorul trebuie să fie unul dintre cei doi jucători',
  ck_jocuri_neterminat: 'Un joc neterminat nu poate avea învingător',
};

function mesajEroare(err) {
  if (err.sqlState === '45000') return err.sqlMessage;
  if (err.errno === 3819) {
    const nume = /'([^']+)'/.exec(err.sqlMessage || '');
    return (nume && CONSTRANGERI[nume[1]]) || err.sqlMessage;
  }
  if (err.code === 'ER_DUP_ENTRY') return 'Există deja un jucător cu acest nume';
  if (err.code === 'ER_DATA_TOO_LONG') return 'Numele poate avea cel mult 30 de caractere';
  if (err.code === 'ER_TRUNCATED_WRONG_VALUE') return 'Dată invalidă';
  if (['ECONNREFUSED', 'ER_ACCESS_DENIED_ERROR', 'ER_BAD_DB_ERROR'].includes(err.code)) {
    return 'Nu mă pot conecta la MySQL (' + err.code + '). Verificați parola și că ați rulat baza_de_date.sql.';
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
  if (!nume) throw new EroareCerere('Completați numele');
  if (!date.data_nasterii) throw new EroareCerere('Completați data nașterii');
  const [rez] = await pool.query(
    `INSERT INTO jucatori (nume, data_nasterii, data_inscrierii)
     VALUES (?, ?, COALESCE(?, CURRENT_DATE))`,
    [nume, date.data_nasterii, date.data_inscrierii || null]);
  return { id_jucator: rez.insertId, mesaj: 'Jucătorul ' + nume + ' a fost adăugat' };
}

async function listaTipuri() {
  const [randuri] = await pool.query('SELECT tip_joc FROM tipuri_joc ORDER BY tip_joc');
  return randuri.map((r) => r.tip_joc);
}

async function listaJocuri() {
  const [randuri] = await pool.query(`
    SELECT j.id_joc, j.tip_joc, j1.nume AS nume1, j2.nume AS nume2,
           j.nr_partide, j.nr_partide_jucate, j.scor_jucator1, j.scor_jucator2,
           j.data_inceput_joc, j.data_sfarsit_joc, w.nume AS invingator
    FROM jocuri j
    JOIN jucatori j1 ON j1.id_jucator = j.jucator1
    JOIN jucatori j2 ON j2.id_jucator = j.jucator2
    LEFT JOIN jucatori w ON w.id_jucator = j.invingator
    ORDER BY (j.data_sfarsit_joc IS NULL) DESC, j.data_inceput_joc DESC`);
  return randuri;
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
  if (rez.affectedRows === 0) throw new EroareCerere('Jocul nu există sau s-a încheiat deja');

  const [[joc]] = await pool.query(`
    SELECT j.nr_partide, j.nr_partide_jucate, j.scor_jucator1, j.scor_jucator2,
           j.data_sfarsit_joc, w.nume AS invingator
    FROM jocuri j LEFT JOIN jucatori w ON w.id_jucator = j.invingator
    WHERE j.id_joc = ?`, [idJoc]);
  const scor = joc.scor_jucator1 + '–' + joc.scor_jucator2;
  if (joc.data_sfarsit_joc) {
    return { incheiat: true, mesaj: 'Jocul ' + idJoc + ' s-a încheiat (' + scor + '). ' +
      (joc.invingator ? 'Câștigă ' + joc.invingator + '.' : 'Egalitate, fără învingător.') };
  }
  return { incheiat: false, mesaj: 'Partidă înregistrată: ' + scor + ' (' +
    joc.nr_partide_jucate + ' din ' + joc.nr_partide + ')' };
}

async function raport(cheie) {
  const r = RAPOARTE[cheie];
  if (!r) throw new EroareCerere('Raport necunoscut');
  const [randuri, campuri] = await pool.query('SELECT * FROM ' + r.vedere);
  return { titlu: r.titlu, coloane: campuri.map((c) => c.name), randuri };
}

function trimite(res, cod, tip, corp) {
  res.writeHead(cod, { 'Content-Type': tip + '; charset=utf-8' });
  res.end(corp);
}

function citesteJson(req) {
  return new Promise((resolve, reject) => {
    let corp = '';
    req.on('data', (bucata) => {
      corp += bucata;
      if (corp.length > 10000) reject(new EroareCerere('Cerere prea mare'));
    });
    req.on('end', () => {
      try { resolve(corp ? JSON.parse(corp) : {}); }
      catch { reject(new EroareCerere('JSON invalid')); }
    });
    req.on('error', reject);
  });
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
    else return trimite(res, 404, 'application/json', JSON.stringify({ eroare: 'Nu există' }));
    trimite(res, 200, 'application/json', JSON.stringify(rezultat));
  } catch (err) {
    const cod = err instanceof EroareCerere || err.sqlState ? 400 : 500;
    if (cod === 500) console.error(err);
    trimite(res, cod, 'application/json', JSON.stringify({ eroare: mesajEroare(err) }));
  }
});


server.listen(PORT, () => {
  console.log('Interfața rulează pe http://localhost:' + PORT);
});
