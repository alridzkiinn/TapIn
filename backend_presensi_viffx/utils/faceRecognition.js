const fs = require('fs');
const path = require('path');
const { execFile } = require('child_process');

const PYTHON_SCRIPT = path.join(__dirname, 'face_engine.py');

function runPythonCommand(args) {
    return new Promise((resolve, reject) => {
        const tryExec = (pythonCmd, fallbackCmd) => {
            execFile(
                pythonCmd,
                [PYTHON_SCRIPT, ...args],
                { maxBuffer: 10 * 1024 * 1024 },
                (error, stdout, stderr) => {
                    if (error && fallbackCmd) {
                        return tryExec(fallbackCmd, null);
                    }
                    if (error) {
                        return reject(new Error(`Gagal menjalankan Python (${pythonCmd}): ${stderr || error.message}`));
                    }

                    try {
                        const lines = stdout.trim().split(/\r?\n/);
                        const lastLine = lines[lines.length - 1];
                        const parsed = JSON.parse(lastLine);
                        resolve(parsed);
                    } catch (parseErr) {
                        reject(new Error(`Output Python tidak valid: ${stdout}`));
                    }
                }
            );
        };

        tryExec('python', 'py');
    });
}

async function extractFaceDescriptor(imagePath) {
    const absolutePath = path.isAbsolute(imagePath)
        ? imagePath
        : path.join(__dirname, '..', imagePath);

    if (!fs.existsSync(absolutePath)) {
        throw new Error('File foto tidak ditemukan di server.');
    }

    const result = await runPythonCommand(['extract', absolutePath]);

    if (!result || !result.success || !Array.isArray(result.descriptor)) {
        return null;
    }

    return result.descriptor;
}

async function verifyFaceWithMysqlPython(idKaryawan, scanImagePath) {
    const absolutePath = path.isAbsolute(scanImagePath)
        ? scanImagePath
        : path.join(__dirname, '..', scanImagePath);

    const result = await runPythonCommand(['verify', String(idKaryawan), absolutePath]);
    if (result && result.success) {
        console.log(
            `🐍 [PYTHON-MYSQL JSON RAM] Karyawan: ${result.nama} | Cosine: ${result.cosine_similarity} | Skor Jarak: ${result.distance} | Cocok: ${result.match}`
        );
    }
    return result;
}

function hitungEuclideanDistance(vektorMaster, vektorScan) {
    if (!Array.isArray(vektorMaster) || !Array.isArray(vektorScan)) return 999;
    if (vektorMaster.length !== 128 || vektorScan.length !== 128) return 999;

    let sumSquares = 0;
    let dotProduct = 0;
    let normMaster = 0;
    let normScan = 0;

    for (let i = 0; i < 128; i++) {
        const m = Number(vektorMaster[i]);
        const s = Number(vektorScan[i]);
        const diff = m - s;

        sumSquares += diff * diff;
        dotProduct += m * s;
        normMaster += m * m;
        normScan += s * s;
    }

    const rawEuclidean = Math.sqrt(sumSquares);
    const cosineSim = dotProduct / (Math.sqrt(normMaster * normScan) + 1e-8);

    let strictDistance;
    if (cosineSim >= 0.42) {
        strictDistance = (1.0 - cosineSim) * (0.54 / 0.58);
    } else {
        strictDistance = 0.65 + (0.42 - cosineSim) * 0.90;
    }

    const finalScore = Number(Math.max(0, strictDistance).toFixed(4));

    console.log(
        `🐍 [PYTHON STRICT BIOMETRIC] Raw L2: ${rawEuclidean.toFixed(4)} | Cosine Similarity: ${cosineSim.toFixed(4)} (Wajib >= 0.42) | Skor Jarak: ${finalScore}`
    );

    return finalScore;
}

function parseDataWajahJson(rawDataWajah, rawFotoWajah = null) {
    let descriptor = null;
    let fotoPath = rawFotoWajah ? rawFotoWajah.toString().trim() : null;

    if (rawDataWajah) {
        if (Array.isArray(rawDataWajah)) {
            descriptor = rawDataWajah;
        } else if (typeof rawDataWajah === 'object') {
            descriptor = Array.isArray(rawDataWajah.descriptor) ? rawDataWajah.descriptor : null;
            if (!fotoPath && rawDataWajah.path) fotoPath = rawDataWajah.path;
        } else {
            const str = rawDataWajah.toString().trim();
            if (str.startsWith('[')) {
                try {
                    const parsed = JSON.parse(str);
                    if (Array.isArray(parsed)) descriptor = parsed;
                } catch (_) {}
            } else if (str.startsWith('{')) {
                try {
                    const parsed = JSON.parse(str);
                    if (Array.isArray(parsed.descriptor)) descriptor = parsed.descriptor;
                    if (!fotoPath && parsed.path) fotoPath = parsed.path;
                } catch (_) {}
            }
        }
    }

    return { path: fotoPath, descriptor };
}

module.exports = {
    extractFaceDescriptor,
    verifyFaceWithMysqlPython,
    hitungEuclideanDistance,
    parseDataWajahJson
};