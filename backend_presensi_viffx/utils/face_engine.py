import sys
import os
import json
import urllib.request
import cv2
import numpy as np
import pymysql

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
MODEL_DIR = os.path.join(BASE_DIR, '..', 'models_ai')
os.makedirs(MODEL_DIR, exist_ok=True)

YUNET_PATH = os.path.join(MODEL_DIR, 'face_detection_yunet_2023mar.onnx')
SFACE_PATH = os.path.join(MODEL_DIR, 'face_recognition_sface_2021dec.onnx')

YUNET_URL = 'https://github.com/opencv/opencv_zoo/raw/main/models/face_detection_yunet/face_detection_yunet_2023mar.onnx'
SFACE_URL = 'https://github.com/opencv/opencv_zoo/raw/main/models/face_recognition_sface/face_recognition_sface_2021dec.onnx'

DB_CONFIG = {
    "host": os.environ.get("DB_HOST", "localhost"),
    "user": os.environ.get("DB_USER", "root"),
    "password": os.environ.get("DB_PASS", ""),
    "database": os.environ.get("DB_NAME", "presensi_viffx"),
    "port": int(os.environ.get("DB_PORT", 3306)),
    "charset": "utf8mb4"
}

def ensure_models():
    if not os.path.exists(YUNET_PATH) or os.path.getsize(YUNET_PATH) < 10000:
        urllib.request.urlretrieve(YUNET_URL, YUNET_PATH)
    if not os.path.exists(SFACE_PATH) or os.path.getsize(SFACE_PATH) < 10000:
        urllib.request.urlretrieve(SFACE_URL, SFACE_PATH)

def extract_128d_vector(image_path):
    """Mengekstrak vektor biometrik wajah dari file gambar menggunakan OpenCV YuNet + SFace"""
    ensure_models()

    if not os.path.exists(image_path):
        return {"success": False, "error": "File gambar tidak ditemukan di server."}

    stream = np.fromfile(image_path, dtype=np.uint8)
    img = cv2.imdecode(stream, cv2.IMREAD_COLOR)

    if img is None:
        return {"success": False, "error": "Gagal membaca format gambar."}

    h, w = img.shape[:2]
    max_dim = 800
    if max(h, w) > max_dim:
        scale = max_dim / float(max(h, w))
        img = cv2.resize(img, (int(w * scale), int(h * scale)), interpolation=cv2.INTER_AREA)
        h, w = img.shape[:2]

    detector = cv2.FaceDetectorYN.create(
        model=YUNET_PATH,
        config="",
        input_size=(w, h),
        score_threshold=0.70,
        nms_threshold=0.3,
        top_k=5000
    )

    _, faces = detector.detect(img)

    if faces is None or len(faces) == 0:
        return {
            "success": False,
            "error": "Wajah manusia tidak terdeteksi dengan jelas! Pastikan wajah menghadap kamera."
        }

    best_face = max(faces, key=lambda f: f[2] * f[3])
    confidence = float(best_face[-1])

    if best_face[2] < 45 or best_face[3] < 45 or confidence < 0.70:
        return {
            "success": False,
            "error": "Kualitas biometrik wajah terlalu rendah/jauh! Harap dekatkan wajah ke kamera."
        }

    recognizer = cv2.FaceRecognizerSF.create(model=SFACE_PATH, config="")
    aligned_face = recognizer.alignCrop(img, best_face)

    feat_orig = recognizer.feature(aligned_face).flatten()
    aligned_flipped = cv2.flip(aligned_face, 1)
    feat_flip = recognizer.feature(aligned_flipped).flatten()

    combined_feat = (feat_orig * 0.75) + (feat_flip * 0.25)
    norm = np.linalg.norm(combined_feat)
    if norm > 0:
        combined_feat = combined_feat / norm

    descriptor_list = [round(float(x), 6) for x in combined_feat]

    return {
        "success": True,
        "confidence": round(confidence, 4),
        "descriptor": descriptor_list
    }

def verify_face_from_mysql(id_karyawan, scan_image_path):
    """
    Menarik atribut JSON data_wajah langsung dari MySQL ke list Python ([...]),
    lalu menghitung pencocokan vektor secara instan di RAM Python menggunakan NumPy!
    """
    conn = pymysql.connect(**DB_CONFIG)
    try:
        with conn.cursor() as cursor:
            cursor.execute(
                "SELECT nama, foto_wajah, data_wajah FROM karyawan WHERE id_Karyawan = %s LIMIT 1",
                (int(id_karyawan),)
            )
            row = cursor.fetchone()
    finally:
        conn.close()

    if not row:
        return {"success": False, "error": "Data karyawan tidak ditemukan di database."}

    nama_karyawan, foto_wajah, raw_json = row

    if not raw_json:
        return {
            "success": False,
            "code": "NO_MASTER_FACE",
            "error": f"Akun {nama_karyawan} belum mendaftarkan biometrik wajah di menu Kelola Profil!"
        }

    if isinstance(raw_json, (list, dict)):
        parsed_json = raw_json
    else:
        parsed_json = json.loads(raw_json)

    if isinstance(parsed_json, dict) and "descriptor" in parsed_json:
        master_list = parsed_json["descriptor"]
    else:
        master_list = parsed_json

    vec_master = np.array(master_list, dtype=np.float32)

    scan_res = extract_128d_vector(scan_image_path)
    if not scan_res.get("success"):
        return {
            "success": False,
            "code": "NO_SCAN_FACE",
            "error": scan_res.get("error", "Wajah tidak terdeteksi pada foto scan.")
        }

    vec_scan = np.array(scan_res["descriptor"], dtype=np.float32)

    norm_m = np.linalg.norm(vec_master)
    norm_s = np.linalg.norm(vec_scan)
    if norm_m == 0 or norm_s == 0 or len(vec_master) != len(vec_scan):
        return {"success": False, "error": "Dimensi vektor biometrik tidak valid."}

    raw_euclidean = float(np.linalg.norm(vec_master - vec_scan))
    cosine_sim = float(np.dot(vec_master, vec_scan) / (norm_m * norm_s))

    if cosine_sim >= 0.42:
        strict_distance = (1.0 - cosine_sim) * (0.54 / 0.58)
        is_match = True
    else:
        strict_distance = 0.65 + (0.42 - cosine_sim) * 0.90
        is_match = False

    final_distance = round(max(0.0, float(strict_distance)), 4)

    return {
        "success": True,
        "match": is_match,
        "nama": nama_karyawan,
        "raw_euclidean": round(raw_euclidean, 4),
        "cosine_similarity": round(cosine_sim, 4),
        "distance": final_distance,
        "descriptor_scan": scan_res["descriptor"]
    }

def main():
    if len(sys.argv) < 2:
        print(json.dumps({"success": False, "error": "Argumen tidak lengkap"}))
        return

    command = sys.argv[1]

    if command == "extract":
        image_path = sys.argv[2]
        print(json.dumps(extract_128d_vector(image_path)))
    elif command == "verify":
        id_karyawan = sys.argv[2]
        scan_image_path = sys.argv[3]
        print(json.dumps(verify_face_from_mysql(id_karyawan, scan_image_path)))

if __name__ == '__main__':
    try:
        main()
    except Exception as e:
        print(json.dumps({"success": False, "error": str(e)}))