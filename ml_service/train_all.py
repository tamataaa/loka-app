"""Train all 4 Loka scikit-learn models, save .joblib artifacts, datasets, and evaluation_report.json."""

from __future__ import annotations

import csv
import json
import re
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

import joblib
import numpy as np
from sklearn.cluster import KMeans
from sklearn.ensemble import RandomForestClassifier, RandomForestRegressor
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import (
    accuracy_score,
    classification_report,
    f1_score,
    mean_absolute_error,
    r2_score,
    silhouette_score,
)
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import StandardScaler

BASE_DIR = Path(__file__).resolve().parent
DATA_DIR = BASE_DIR / "data"
MODELS_DIR = BASE_DIR / "models"
SEED_SQL_PATH = BASE_DIR.parent / "supabase" / "seed.sql"
REPORT_PATH = BASE_DIR / "evaluation_report.json"

RANDOM_SEED = 42


# ---------------------------------------------------------------------------
# Seed SQL Extraction (Supabase Semarang Cafes)
# ---------------------------------------------------------------------------
def _split_sql_tuple(tuple_body: str) -> List[str]:
    """Split a SQL VALUES(...) body respecting single-quoted strings and escaped quotes."""
    values: List[str] = []
    current: List[str] = []
    in_quotes = False
    i = 0
    n = len(tuple_body)
    while i < n:
        ch = tuple_body[i]
        if ch == "'":
            if in_quotes and i + 1 < n and tuple_body[i + 1] == "'":
                current.append("'")
                i += 2
                continue
            in_quotes = not in_quotes
            i += 1
            continue
        if ch == "," and not in_quotes:
            values.append("".join(current).strip())
            current = []
            i += 1
            continue
        current.append(ch)
        i += 1
    values.append("".join(current).strip())
    return values


def extract_seed_cafes(seed_sql_path: Path = SEED_SQL_PATH) -> List[Dict[str, Any]]:
    """Extract Semarang cafe rows from supabase/seed.sql if available."""
    try:
        if not seed_sql_path.exists():
            return []
        raw = seed_sql_path.read_text(encoding="utf-8", errors="ignore")
    except OSError:
        return []
    marker = "VALUES"
    idx = raw.find(marker)
    if idx == -1:
        return []

    values_block = raw[idx + len(marker) :]
    conflict_idx = values_block.find("ON CONFLICT")
    if conflict_idx != -1:
        values_block = values_block[:conflict_idx]

    pattern = re.compile(r"\(\s*'22222222-[^']+'.*?\n\)", re.DOTALL)
    cafes: List[Dict[str, Any]] = []
    for match in pattern.finditer(values_block):
        body = match.group(0)[1:-1].strip()
        cols = _split_sql_tuple(body)
        if len(cols) < 22:
            continue

        outlet_raw = cols[8].strip().lower()
        noise_raw = cols[10].strip().lower()
        price_raw = cols[12].strip()
        price_idr = int(price_raw) if price_raw.isdigit() else 20000
        is_24h = cols[15].strip().lower() == "true"
        is_late = cols[16].strip().lower() == "true"
        has_musholla = cols[17].strip().lower() == "true"
        has_meeting_room = cols[19].strip().lower() == "true"

        outlet_score = 4 if outlet_raw == "abundant" else (2 if outlet_raw == "scarce" else 3)
        noise_level = 2 if noise_raw == "quiet" else (4 if noise_raw == "lively" else 3)
        price_level = 1 if price_idr <= 16000 else (2 if price_idr <= 28000 else 3)

        cafes.append(
            {
                "name": cols[1].strip(),
                "district": cols[4].strip(),
                "outlet_score": outlet_score,
                "noise_level": noise_level,
                "min_menu_price_idr": price_idr,
                "price_level": price_level,
                "is_24_hours": is_24h,
                "is_late_night": is_late,
                "has_musholla": has_musholla,
                "has_meeting_room": has_meeting_room,
            }
        )
    return cafes


# ---------------------------------------------------------------------------
# Model 1: Analisis Sentimen Ulasan Pengunjung (TF-IDF + LogisticRegression)
# ---------------------------------------------------------------------------
def _write_csv(path: Path, rows: List[Dict[str, Any]], fieldnames: List[str]) -> None:
    with path.open("w", newline="", encoding="utf-8") as fh:
        writer = csv.DictWriter(fh, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(rows)


def build_sentiment_dataset() -> List[Dict[str, str]]:
    """Create a balanced, realistic 300-sample Indonesian cafe review dataset (100 per class)."""
    positive_reviews = [
        "Wi-Fi kencang banget dan stabil buat video call HD tanpa putus.",
        "Colokan listrik banyak di setiap meja, nyaman sekali untuk WFC seharian.",
        "Kopinya enak, barista ramah, dan suasananya tenang banget buat fokus nugas.",
        "AC dingin, kursi empuk, dan musiknya pelan cocok buat kerja remote.",
        "Tempat terbaik buat meeting online di Semarang, koneksi internet kencang.",
        "Harga menu sangat terjangkau untuk mahasiswa dan rasanya enak banget.",
        "Musholla bersih dan wangi, area kerja luas, rapi, dan nyaman sekali.",
        "Pencahayaan hangat bikin betah kerja berjam-jam sampai malam.",
        "Kecepatan unduh dan unggah sangat kencang, kirim file besar super lancar.",
        "Pelayanan cepat, stafnya sangat ramah, membantu, dan sopan.",
        "Area indoor sejuk dan tenang, sangat direkomendasikan buat fokus deadline.",
        "Es kopi susunya enak mantap, croissant segar, dan Wi-Fi sangat lancar.",
        "Parkiran luas, meja kerja panjang, dan colokan banyak di mana-mana.",
        "Spot favorit di Tembalang buat nugas kelompok, suasana nyaman dan kondusif.",
        "Suasana heritage yang tenang dan nyaman, sangat produktif untuk WFC.",
        "Pagi hari sepi dan adem, internet kencang banget buat Zoom meeting.",
        "Menu makanannya enak dan variatif dengan harga terjangkau di kantong.",
        "Toilet dan musholla sangat bersih terawat, bikin betah kerja lama.",
        "Koneksi Wi-Fi stabil dan lancar meskipun kafe ramai di sore hari.",
        "Buka 24 jam dengan colokan banyak, penyelamat banget pas nugas malam.",
        "Interior estetik dan bersih, meja luas sangat nyaman untuk laptop.",
        "Kualitas kopi konsisten enak dan suasana ruangannya tenang bikin fokus.",
        "Pengalaman WFC sangat memuaskan, Wi-Fi kencang tanpa kendala sama sekali.",
        "Recommended banget buat freelancer yang butuh tempat tenang dan nyaman.",
        "AC sangat dingin dan nyaman, tidak pengap, cocok kerja seharian.",
        "Harganya terjangkau dan worth it dengan fasilitas lengkap serta Wi-Fi cepat.",
        "Barista ramah dan cepat melayani, tempat bersih dan sangat nyaman.",
        "Sangat cocok untuk meeting online karena tenang dan tersedia ruang rapat.",
        "Kursi empuk dan nyaman bikin betah kerja remote berjam-jam.",
        "Matcha latte enak banget, tempatnya bersih, adem, dan tenang buat belajar.",
        "Koneksi internet kencang dan stabil untuk upload file besar maupun meeting.",
        "Banyak pilihan tempat duduk nyaman dengan colokan banyak di tiap sudut.",
        "Suasana tenang di lantai dua, benar-benar ideal dan nyaman buat fokus kerja.",
        "Pelayanannya cepat dan ramah, pesanan kopi enak sesuai permintaan.",
        "Kafe favorit di Semarang Tengah, kopinya enak dan Wi-Fi ngebut.",
        "Colokan listrik melimpah hampir di seluruh meja, sangat ramah pekerja WFC.",
        "Pagi-pagi WFC di sini bikin produktif karena bersih, tenang, dan sejuk.",
        "Minuman segar enak, makanan lezat, dan Wi-Fi kencang stabil seharian.",
        "Suasana tenang tidak berisik, sangat nyaman untuk meeting dan telepon klien.",
        "Sangat puas dengan kenyamanan kerja, AC dingin, dan pelayanan ramah.",
        "Porsi makanannya mantap, harga terjangkau, dan suasana sangat mendukung WFC.",
        "Ruang indoor AC dingin dan sejuk sekali, bikin betah fokus nugas.",
        "Akses mudah, parkiran luas, tempat bersih, dan suasana sangat nyaman.",
        "Wi-Fi cepat dan stabil, ping rendah sangat cocok buat Zoom meeting.",
        "Desain minimalis rapi, meja luas nyaman untuk laptop, dan colokan banyak.",
        "Favorit buat lembur skripsi karena tenang, dingin, dan internet kencang.",
        "Rasa kopinya enak mantap, barista sangat ramah, dan harga bersahabat.",
        "Sangat puas dengan fasilitas colokan banyak, AC dingin, dan Wi-Fi lancar.",
        "Kafe bersih dan rapi dari pagi sampai malam, sangat direkomendasikan.",
        "Harga kopi sangat terjangkau buat mahasiswa dan rasanya enak banget.",
        "Tempat strategis dekat kampus, tenang, adem, dan nyaman buat nugas.",
        "Kualitas Wi-Fi kencang melebihi ekspektasi, streaming dan call super lancar.",
        "Area outdoor sejuk dan asri, kopi enak, suasana tenang bikin betah.",
        "Pencahayaan nyaman, suasana tenang, sangat ideal untuk rapat daring.",
        "Staf sangat ramah dan cepat merapikan meja, pelayanan memuaskan sekali.",
        "Nyaman sekali untuk kerja fokus sendiri maupun meeting tim di sini.",
        "Rekomendasi terbaik buat WFC di Kota Lama, Wi-Fi kencang dan tempat bersih.",
        "Pastry enak buat teman nugas, harga terjangkau, dan colokan banyak.",
        "Stopkontak banyak dan semua berfungsi baik, sangat memudahkan kerja laptop.",
        "Kafe ini bikin produktif banget, pasti balik lagi karena nyaman dan tenang.",
        "Koneksi Wi-Fi sangat kencang, meeting HD lancar tanpa lag sama sekali.",
        "Tempatnya luas, bersih, sejuk, dan tenang sehingga nyaman untuk fokus.",
        "Kopi susu dan camilannya enak banget, pelayanan ramah, bikin betah.",
        "AC adem pas, musik tenang, Wi-Fi ngebut, paket lengkap untuk WFC.",
        "Sangat ramah pekerja remote, meja luas, colokan banyak, dan suasana tenang.",
        "Menu minuman enak segar, tempat bersih, dan harga sangat terjangkau.",
        "Wi-Fi cepat stabil dan gampang tersambung, sangat memuaskan untuk kerja.",
        "Suasana tenang dan bersih, sangat nyaman buat fokus baca dan nugas.",
        "Kebersihan ruangan, toilet, dan musholla juara, staf juga sangat ramah.",
        "Tempat kerja paling nyaman di Semarang, internet kencang dan kopi enak.",
        "Kopi susu gula aren enak banget, AC dingin, dan colokan tersedia banyak.",
        "Parkiran luas aman, pelayanan cepat ramah, dan suasana tenang buat WFC.",
        "Meja kerja luas dan kokoh, sangat nyaman untuk laptop serta banyak colokan.",
        "Kualitas layanan selalu memuaskan, tempat bersih, kopi enak, dan harga ramah.",
        "Suasana lantai atas tenang dan sejuk, nyaman banget sambil minum kopi enak.",
        "Internet kencang, tempat adem, harga terjangkau, sangat direkomendasikan.",
        "Sangat nyaman dan tenang untuk meeting panjang, koneksi Wi-Fi super stabil.",
        "Dessert enak, suasana cozy tenang, dan pelayanan staf sangat ramah.",
        "Tidak pernah mengecewakan, selalu nyaman, bersih, dan Wi-Fi kencang buat WFC.",
        "Kombinasi sempurna antara kopi enak, colokan banyak, AC dingin, dan harga ramah.",
        "Pelayanan cepat ramah, kopi nikmat, dan jaringan Wi-Fi lancar banget.",
        "Tempat WFC terbaik, tenang, bersih, adem, dan colokan di setiap kursi.",
        "Sangat direkomendasikan untuk mahasiswa, harga murah dan internet ngebut.",
        "Ruangan ber-AC sejuk dan tenang, sangat nyaman untuk fokus menyelesaikan tugas.",
        "Kopi enak, staf sopan ramah, meja luas, dan koneksi Wi-Fi sangat stabil.",
        "Betah banget kerja di sini, fasilitas lengkap, bersih, dan suasana kondusif.",
        "Colokan melimpah, Wi-Fi cepat, dan minuman enak dengan harga terjangkau.",
        "Meeting online lancar jaya karena suasana tenang dan Wi-Fi sangat kencang.",
        "AC sejuk, kursi nyaman, kopi mantap, tempat favorit untuk kerja remote.",
        "Musholla bersih, parkiran luas, pelayanan ramah, dan koneksi internet lancar.",
        "Suasana nyaman tenang, harga bersahabat, cocok sekali buat nugas seharian.",
        "Kafe bersih dan modern, Wi-Fi kencang, serta banyak colokan listrik.",
        "Barista ramah cepat, rasa kopi juara, dan area kerja sangat nyaman.",
        "Internet ngebut tanpa putus, AC dingin, dan sangat tenang buat fokus.",
        "Harga sangat terjangkau untuk kualitas kopi enak dan fasilitas WFC lengkap.",
        "Tempat luas rapi, tenang, dan nyaman untuk bekerja maupun meeting klien.",
        "Kopi enak banget, suasana adem tenang, dan Wi-Fi stabil sampai malam.",
        "Pelayanan sangat memuaskan, tempat bersih, dan colokan mudah ditemukan.",
        "Sangat produktif kerja di sini karena internet cepat dan tidak berisik.",
        "Spot WFC juara di Semarang, kopi enak, AC sejuk, dan layanan ramah.",
    ]

    neutral_reviews = [
        "Tempatnya cukup oke untuk duduk sebentar, Wi-Fi standar saja.",
        "Kopi lumayan tapi rasanya standar seperti kafe biasa pada umumnya.",
        "Suasana agak ramai saat makan siang, masih cukup standar untuk kerja biasa.",
        "Harga menu standar kafe Semarang, porsi cukup dan rasa biasa saja.",
        "Colokan hanya ada di beberapa meja, cukup lumayan kalau datang pagi.",
        "AC cukup terasa tapi biasa saja, tidak terlalu dingin dan tidak panas.",
        "Pelayanan biasa saja, pesanan datang dalam waktu standar yang wajar.",
        "Wi-Fi lumayan cukup untuk browsing ringan, standar untuk tugas biasa.",
        "Tempat cukup rapi dengan desain biasa saja yang fungsional.",
        "Parkiran tidak terlalu luas tapi masih cukup untuk beberapa motor.",
        "Musik latar terdengar cukup wajar, lumayan aman kalau pakai earphone.",
        "Jam buka standar dari pagi sampai malam, cukup oke untuk kunjungan biasa.",
        "Menu makanan cukup beragam namun rasanya cenderung standar dan biasa.",
        "Meja ukurannya sedang, masih cukup lumayan untuk satu laptop saja.",
        "Sinyal Wi-Fi di tengah cukup oke, di pojok biasa saja agak standar.",
        "Tempatnya lumayan untuk nugas singkat satu sampai dua jam saja.",
        "Harga kopi standar menengah, cukup wajar sesuai lokasi kafe.",
        "Kapasitas duduk standar, biasanya cukup tersedia di pagi hari kerja.",
        "Suasana biasa saja, campuran pengunjung kerja ringan dan pengunjung biasa.",
        "Pencahayaan di ruangan cukup standar, beberapa sudut agak biasa saja.",
        "Rasa latte standar kafe pada umumnya, cukup lumayan diminum siang hari.",
        "Tidak ada ruang rapat khusus, tapi cukup wajar buat diskusi santai biasa.",
        "Kecepatan internet cukup standar untuk cek email dan dokumen ringan.",
        "Musholla ukurannya biasa saja namun cukup memadai untuk sholat.",
        "Kursi standar kayu, cukup lumayan untuk duduk satu hingga dua jam.",
        "Antrean kasir cukup ramai saat sore tapi masih dalam batas wajar.",
        "Area outdoor biasa saja, cukup oke saat sore hari yang tidak terik.",
        "Secara keseluruhan tempatnya biasa saja, cukup oke sebagai alternatif.",
        "Lokasi cukup mudah dicari meskipun jalan di depannya biasa saja.",
        "Pilihan camilan standar tidak terlalu banyak, cukup untuk teman ngopi.",
        "Wi-Fi cukup lumayan saat sepi, standar saja ketika pengunjung mulai datang.",
        "Toilet cukup terjaga dengan ukuran standar yang biasa saja.",
        "Suasana tergolong netral dan standar, tidak terlalu sepi maupun gaduh.",
        "Staf melayani standar seperlunya, proses bayar berjalan cukup wajar.",
        "Kualitas cappuccino biasa saja, lumayan untuk menemani baca sebentar.",
        "Tersedia beberapa colokan di dinding saja, cukup lumayan kalau kebagian.",
        "Harga minuman standar wajar untuk area pusat kota Semarang.",
        "Meja indoor jumlahnya biasa saja, cukup sering terisi di akhir pekan.",
        "Suhu ruangan cukup normal, standar untuk aktivitas kerja ringan.",
        "Cukup oke dijadikan alternatif kalau tempat langganan sedang penuh.",
        "Makanan datang cukup wajar, minuman menunggu waktu standar antrean.",
        "Koneksi cukup stabil untuk browsing biasa, lumayan untuk kerja ringan.",
        "Suasana sore agak hidup tapi masih cukup wajar untuk mengetik biasa.",
        "Tampilan bangunan biasa saja namun masih terlihat cukup rapi.",
        "Menu teh dan cokelat rasanya standar, cukup wajar sesuai harganya.",
        "Parkir mobil agak terbatas, cukup disarankan datang lebih awal saja.",
        "Kursi sofa hanya sedikit, sisanya kursi standar biasa saja.",
        "Kecepatan unggah standar rata-rata, cukup untuk kirim dokumen ringan.",
        "Pelayanan kasir berjalan normal standar tanpa hal yang menonjol.",
        "Pagi hari cukup santai, siang hari suasana standar seperti kafe biasa.",
        "Tidak ada kelebihan khusus tapi secara fungsi sudah cukup memadai.",
        "Rasa espresso standar dan biasa saja, cukup mudah diminum.",
        "Wi-Fi cukup lumayan walaupun perlu login ulang setelah beberapa jam.",
        "Kondisi AC di ruang utama cukup wajar untuk duduk bekerja biasa.",
        "Porsi makanan cukup sedang dan rasanya lumayan standar saja.",
        "Suara jalanan luar terdengar samar, masih cukup wajar di area depan.",
        "Dekorasi sederhana biasa saja, cukup rapi untuk kunjungan singkat.",
        "Colokan tersedia di meja pinggir saja, area tengah standar tanpa colokan.",
        "Waktu tunggu pesanan cukup standar sekitar sepuluh menit.",
        "Kafe ini cukup memadai sekadar singgah minum kopi dan kerja ringan.",
        "Keseimbangan harga dan fasilitas tergolong rata-rata dan standar saja.",
        "Lokasi cukup terjangkau dan standar diakses dari jalan utama.",
        "Rasa kue standar manis biasa, cukup sesuai selera umum.",
        "Wi-Fi lumayan cukup untuk tugas ringan saat jam tidak terlalu sibuk.",
        "Kursi luar cukup biasa saja, lumayan dipakai duduk sore hari.",
        "Kebersihan ruangan cukup standar pada kunjungan hari biasa.",
        "Stok menu cukup lengkap walaupun beberapa item biasa habis malam hari.",
        "Tingkat kebisingan sedang dan wajar, masih cukup oke pakai headset.",
        "Pembayaran nontunai tersedia dan prosesnya standar berjalan normal.",
        "Secara umum pengalaman berkunjung biasa saja dan cukup wajar.",
        "Menu es kopi terbilang standar tanpa keistimewaan rasa tertentu.",
        "Ukuran ruangan sedang, tata letak biasa saja namun cukup rapi.",
        "Jarak antar meja cukup standar untuk duduk kerja maupun ngobrol pelan.",
        "Kecepatan Wi-Fi cukup lumayan untuk kebutuhan browsing standar harian.",
        "Tempat ini biasa saja, tidak buruk dan tidak istimewa, cukup standar.",
        "Area indoor cukup wajar di siang hari untuk mengerjakan tugas ringan.",
        "Pelayanan standar sesuai antrean, staf sopan seperlunya saja.",
        "Harga minuman standar dua puluh ribuan, cukup umum di Semarang.",
        "Fasilitas dasar cukup tersedia walaupun tidak selengkap ruang kerja khusus.",
        "Pengalaman kerja biasa saja, cukup oke sebagai opsi cadangan sesekali.",
        "Rasa kopi cukup standar, tempat biasa saja namun lumayan bersih.",
        "Colokan terbatas di beberapa sudut, cukup oke kalau dapat meja pinggir.",
        "Wi-Fi standar rata-rata, cukup buat buka dokumen tanpa masalah besar.",
        "AC cukup terasa biasa saja, lumayan buat duduk kerja satu jam.",
        "Harga standar menengah, rasa makanan lumayan biasa saja.",
        "Suasana kafe moderat dan wajar, cukup oke untuk baca buku santai.",
        "Pelayanan biasa saja tidak terlalu cepat namun masih cukup wajar.",
        "Tempat duduk cukup memadai saat pagi, siang agak standar penuh.",
        "Kopi dan camilan rasanya lumayan biasa saja, sesuai harga standar.",
        "Koneksi internet biasa saja, cukup untuk kerja ringan dan chat.",
        "Parkiran standar ukuran kafe kecil, cukup muat untuk motor.",
        "Pencahayaan cukup wajar, desain interior sederhana dan biasa saja.",
        "Suasana cukup netral untuk mampir sebentar sambil membuka laptop.",
        "Menu kopi biasa saja tapi masih cukup lumayan dinikmati.",
        "Kebersihan cukup terjaga secara standar, tidak ada yang istimewa.",
        "Waktu penyajian cukup wajar, rasa minuman standar kafe umumnya.",
        "Tempat lumayan oke untuk singgah kerja ringan di siang hari.",
        "Fasilitas colokan dan Wi-Fi tergolong standar rata-rata saja.",
        "Kafe biasa saja yang cukup fungsional buat istirahat dan buka email.",
        "Keseluruhan pengalaman cukup standar, lumayan untuk kunjungan singkat.",
    ]

    negative_reviews = [
        "Wi-Fi lemot banget dan sering putus-putus, gagal total buat meeting online.",
        "Colokan listrik sangat terbatas dan banyak yang rusak tidak menyala.",
        "Terlalu berisik dan musiknya keras sekali, sangat tidak cocok buat kerja.",
        "AC panas dan ruangannya pengap banget, bikin tidak betah duduk lama.",
        "Pelayanan lambat banget dan staf jutek tidak ramah saat melayani.",
        "Harga terlalu mahal untuk rasa kopi hambar dan kualitas mengecewakan.",
        "Internet lemot dan mati total sejak siang, sangat mengecewakan buat WFC.",
        "Meja kotor belum dibersihkan dan lantai lengket, tempatnya jorok.",
        "Kursi keras tidak nyaman dan meja sempit, bikin sakit punggung.",
        "Parkiran sangat sempit dan susah keluar, sangat merepotkan sekali.",
        "Sinyal Wi-Fi putus-putus terus dan lemot, mengganggu sekali saat deadline.",
        "Toilet bau kotor dan tidak terawat, fasilitas sangat mengecewakan.",
        "Pesanan salah dan datang lambat sekali, pelayanan sangat buruk.",
        "Suasana terlalu berisik dan gaduh sekali, susah fokus mengetik.",
        "Minuman terlalu manis hambar dan mahal, tidak sebanding sama sekali.",
        "Colokan tidak ada di area indoor dan Wi-Fi lemot, buruk buat WFC.",
        "Tempatnya sempit, pengap, dan sesak sekali, sangat tidak nyaman.",
        "AC panas rusak dan berisik, sangat mengganggu konsentrasi kerja.",
        "Makanan mengecewakan, disajikan dingin, lambat, dan rasanya tidak enak.",
        "Koneksi Wi-Fi sering putus saat upload tugas, benar-benar mengecewakan.",
        "Pencahayaan terlalu gelap, ruangan pengap, dan tidak nyaman buat laptop.",
        "Musholla kotor bau apek, sangat tidak terawat dan mengecewakan.",
        "Barista jutek tidak ramah dan pelayanan sangat lambat sekali.",
        "Asap rokok masuk ruangan indoor, bikin sesak dan sangat tidak nyaman.",
        "Harga mahal overpriced tapi Wi-Fi lemot dan fasilitas buruk sekali.",
        "Kafe ini buruk untuk WFC, terlalu berisik, panas, dan minim colokan.",
        "Kopi terasa gosong tidak enak dan harganya terlalu mahal.",
        "Banyak lalat dan meja kotor lengket, kebersihan sangat buruk.",
        "Meja goyang rusak dan kursi sempit, sangat tidak nyaman dipakai kerja.",
        "Wi-Fi lemot putus terus dan dibatasi, sangat mengecewakan pelanggan.",
        "Ruangan bau tidak sedap, panas, dan pengap sekali.",
        "Pengalaman terburuk, pelayanan lambat jutek dan internet mati lemot.",
        "Suara bising berisik terus-terusan mengganggu saat meeting online.",
        "Parkiran sempit kacau dan pelayanan sangat mengecewakan.",
        "Pesanan datang lambat dan dingin, kualitas makanan sangat buruk.",
        "Sangat tidak direkomendasikan buat WFC karena berisik dan colokan rusak.",
        "Password Wi-Fi gagal terus dan internet sangat lemot tidak bisa dipakai.",
        "AC panas banget seperti mati, ruangan gerah dan pengap sekali.",
        "Staf tidak ramah dan lambat melayani antrean yang berantakan.",
        "Kualitas makanan kering tidak enak dan harganya terlalu mahal.",
        "Area duduk kotor penuh sampah, kebersihan benar-benar buruk.",
        "Ping tinggi dan Wi-Fi lemot bikin lag parah saat Zoom meeting.",
        "Kursi rusak tidak nyaman dan meja kotor belum dilap staf.",
        "Overpriced mahal banget untuk kopi tidak enak dan tempat pengap.",
        "Tidak ramah buat nugas karena tidak ada colokan dan terlalu berisik.",
        "Musik terlalu keras berisik bikin pusing, gagal total buat fokus.",
        "Antrean kacau, pelayanan lambat, dan pesanan terlewat begitu saja.",
        "Layanan kasir lambat error dan staf jutek tidak membantu.",
        "Toilet kotor bau dan air mati, pengalaman sangat buruk.",
        "Suhu ruangan panas gerah dan pengap, AC rusak tidak dingin.",
        "Kafe kotor tidak rapi, meja lengket, dan pelayanan mengecewakan.",
        "Koneksi super lemot dan sering disconnect, sangat tidak layak WFC.",
        "Rasa matcha tidak enak aneh, mahal, dan sangat mengecewakan.",
        "Terlalu penuh, sempit, dan berisik parah, tidak bisa fokus kerja.",
        "Colokan listrik rusak tidak berfungsi dan jumlahnya sangat sedikit.",
        "Tidak akan balik lagi, tempat panas, berisik, dan Wi-Fi lemot.",
        "Pesanan datang sangat lambat padahal kafe sedang tidak ramai.",
        "Bau dapur menyengat di ruangan pengap, sangat tidak nyaman.",
        "Harga mahal tapi pelayanan lambat jutek dan internet lemot.",
        "Wi-Fi putus-putus terus dan gagal tersambung sejak datang.",
        "Lantai kotor licin, tempat sempit, dan sangat tidak terawat.",
        "Suasana gaduh berisik sekali, tidak cocok untuk meeting maupun belajar.",
        "Porsi kecil, rasa tidak enak, dan harga terlalu mahal overpriced.",
        "Kecepatan internet sangat lemot parah, benar-benar buruk buat WFC.",
        "Sangat kecewa dengan meja kotor, gelas bekas, dan staf tidak ramah.",
        "Kafe berisik, sempit, panas, dan sangat tidak nyaman buat kerja.",
        "Pelayanan berantakan sangat lambat dan pesanan sering keliru.",
        "AC mati ruangan panas gerah sekali, bikin cepat pusing dan pulang.",
        "Minuman hambar tidak enak, terlalu mahal, dan mengecewakan sekali.",
        "Tidak ada sudut tenang, terlalu berisik, pengap, dan sesak.",
        "Staf jutek tidak ramah dan lambat sekali merespons pelanggan.",
        "Wi-Fi mati putus saat presentasi penting, pengalaman sangat buruk.",
        "Colokan listrik dimatikan rusak dan sangat minim untuk pengunjung.",
        "Kualitas kafe jauh di bawah ekspektasi, kotor, panas, dan mahal.",
        "Parkir sempit susah keluar dan suasana di dalam sangat bising.",
        "Meja sempit tidak nyaman, kursi keras, dan internet sangat lemot.",
        "Ruangan bau apek, AC panas, dan kebersihan sangat mengecewakan.",
        "Sangat buruk untuk kerja remote karena Wi-Fi lemot dan terlalu berisik.",
        "Harga mahal sekali tapi kopi tidak enak dan pelayanan sangat jutek.",
        "Pengalaman mengecewakan parah, fasilitas banyak rusak dan kotor.",
        "Internet lemot banget, colokan tidak ada, dan AC panas gerah.",
        "Sangat berisik dan pelayanan lambat, tidak cocok buat fokus nugas.",
        "Kopi tidak enak, harga overpriced mahal, dan meja kotor sekali.",
        "Wi-Fi sering putus-putus, ruangan pengap panas, sangat tidak nyaman.",
        "Pelayanan buruk jutek, pesanan lambat, dan tempatnya terlalu sempit.",
        "Toilet bau kotor, musik terlalu keras berisik, sangat mengecewakan.",
        "Colokan rusak semua dan Wi-Fi super lambat, gagal buat kerja remote.",
        "Makanan dingin tidak enak dan harga mahal tidak masuk akal.",
        "Suasana gaduh panas pengap, benar-benar buruk buat meeting online.",
        "Kafe kotor berantakan, staf tidak ramah, dan koneksi internet mati.",
        "Sangat mengecewakan, Wi-Fi lemot, AC panas, dan parkir sempit.",
        "Harga terlalu mahal untuk fasilitas buruk dan kopi yang hambar.",
        "Terlalu bising berisik dan tidak ada colokan listrik yang menyala.",
        "Pelayanan super lambat mengecewakan, minuman datang tidak sesuai.",
        "Ruangan gerah panas, meja lengket kotor, dan internet sering putus.",
        "Tidak nyaman sama sekali, kursi keras, sempit, dan sangat berisik.",
        "Wi-Fi buruk lemot parah, staf jutek, dan harga sangat overpriced.",
        "Kualitas kopi mengecewakan, tempat pengap kotor, tidak direkomendasikan.",
        "Bising sekali, colokan minim rusak, dan koneksi internet lambat.",
        "Sangat buruk dan mengecewakan, tidak layak untuk kerja maupun WFC.",
    ]

    assert len(positive_reviews) == 100
    assert len(neutral_reviews) == 100
    assert len(negative_reviews) == 100

    rows = (
        [{"text": t, "sentiment": "Positif"} for t in positive_reviews]
        + [{"text": t, "sentiment": "Netral"} for t in neutral_reviews]
        + [{"text": t, "sentiment": "Negatif"} for t in negative_reviews]
    )
    seen = set()
    unique_rows: List[Dict[str, str]] = []
    for row in rows:
        if row["text"] not in seen:
            seen.add(row["text"])
            unique_rows.append(row)
    return unique_rows


def train_sentiment_model(
    save_artifacts: bool = True,
) -> Tuple[Pipeline, Dict[str, Any]]:
    rows = build_sentiment_dataset()
    if save_artifacts:
        _write_csv(
            DATA_DIR / "sentiment_reviews_id.csv",
            rows,
            ["text", "sentiment"],
        )

    texts = [r["text"] for r in rows]
    labels = [r["sentiment"] for r in rows]
    X_train, X_test, y_train, y_test = train_test_split(
        texts,
        labels,
        test_size=0.2,
        stratify=labels,
        random_state=RANDOM_SEED,
    )

    pipeline = Pipeline(
        [
            (
                "tfidf",
                TfidfVectorizer(
                    ngram_range=(1, 2),
                    sublinear_tf=True,
                    lowercase=True,
                    min_df=2,
                ),
            ),
            (
                "clf",
                LogisticRegression(
                    max_iter=1000,
                    random_state=RANDOM_SEED,
                ),
            ),
        ]
    )
    pipeline.fit(X_train, y_train)
    y_pred = pipeline.predict(X_test)

    acc = float(accuracy_score(y_test, y_pred))
    f1 = float(f1_score(y_test, y_pred, average="macro"))
    cls_report = classification_report(y_test, y_pred, output_dict=True, zero_division=0)

    model_path = MODELS_DIR / "sentiment_pipeline.joblib"
    if save_artifacts:
        joblib.dump(pipeline, model_path, compress=3)

    report = {
        "algorithm": "TfidfVectorizer(ngram_range=(1,2)) + LogisticRegression",
        "artifact": f"models/{model_path.name}",
        "dataset_rows": int(len(rows)),
        "train_samples": int(len(X_train)),
        "test_samples": int(len(X_test)),
        "classes": list(pipeline.classes_),
        "metrics": {
            "accuracy": round(acc, 4),
            "f1_macro": round(f1, 4),
        },
        "classification_report": cls_report,
    }
    return pipeline, report


# ---------------------------------------------------------------------------
# Model 2: Prediksi Kelas Kelayakan WFC (RandomForestClassifier)
# ---------------------------------------------------------------------------
WFC_FEATURES = [
    "download_mbps",
    "upload_mbps",
    "ping_ms",
    "outlet_score",
    "noise_level",
    "rating",
]


def build_wfc_dataset(
    seed_cafes: List[Dict[str, Any]], rng: np.random.Generator
) -> List[Dict[str, Any]]:
    """Adapt seed.sql cafes and generate 420 balanced, realistic WFC records."""
    rows: List[Dict[str, Any]] = []

    def add_sample(label: str, dl: float, ul: float, ping: float, outlet: int, noise: int, rating: float) -> None:
        rows.append(
            {
                "download_mbps": round(float(np.clip(dl, 2.0, 300.0)), 1),
                "upload_mbps": round(float(np.clip(ul, 1.0, 200.0)), 1),
                "ping_ms": round(float(np.clip(ping, 5.0, 350.0)), 1),
                "outlet_score": int(np.clip(round(outlet), 1, 5)),
                "noise_level": int(np.clip(round(noise), 1, 5)),
                "rating": round(float(np.clip(rating, 1.0, 5.0)), 2),
                "wfc_class": label,
            }
        )

    # Generate balanced base records anchored to the 3 WFC suitability classes
    per_class = 140
    for _ in range(per_class):
        # Ideal Meeting: fast symmetric Wi-Fi, low ping, quiet, strong outlets & rating
        add_sample(
            "Ideal Meeting",
            dl=rng.normal(95, 22),
            ul=rng.normal(48, 14),
            ping=rng.normal(22, 10),
            outlet=rng.choice([4, 5], p=[0.4, 0.6]),
            noise=rng.choice([1, 2], p=[0.45, 0.55]),
            rating=rng.normal(4.6, 0.28),
        )
        # Cocok Nugas: decent Wi-Fi, plenty outlets, moderate noise
        add_sample(
            "Cocok Nugas",
            dl=rng.normal(46, 13),
            ul=rng.normal(20, 7),
            ping=rng.normal(44, 15),
            outlet=rng.choice([3, 4, 5], p=[0.35, 0.45, 0.20]),
            noise=rng.choice([2, 3, 4], p=[0.20, 0.65, 0.15]),
            rating=rng.normal(4.15, 0.32),
        )
        # Nongkrong Santai: slower Wi-Fi or fewer outlets / louder ambience
        add_sample(
            "Nongkrong Santai",
            dl=rng.normal(18, 9),
            ul=rng.normal(7, 4),
            ping=rng.normal(95, 35),
            outlet=rng.choice([1, 2, 3], p=[0.40, 0.42, 0.18]),
            noise=rng.choice([3, 4, 5], p=[0.18, 0.42, 0.40]),
            rating=rng.normal(3.85, 0.45),
        )

    # Adapt real Semarang seed cafes into the dataset
    for cafe in seed_cafes:
        has_meeting = cafe["has_meeting_room"]
        outlet = cafe["outlet_score"]
        noise = cafe["noise_level"]
        if has_meeting and noise <= 2:
            label = "Ideal Meeting"
            dl = rng.uniform(75, 130)
            ul = rng.uniform(35, 65)
            ping = rng.uniform(12, 32)
            rating = rng.uniform(4.4, 4.9)
        elif outlet >= 4 and noise <= 3:
            label = "Cocok Nugas"
            dl = rng.uniform(35, 65)
            ul = rng.uniform(14, 30)
            ping = rng.uniform(28, 58)
            rating = rng.uniform(4.0, 4.6)
        else:
            label = "Nongkrong Santai"
            dl = rng.uniform(10, 28)
            ul = rng.uniform(4, 12)
            ping = rng.uniform(55, 125)
            rating = rng.uniform(3.5, 4.3)
        add_sample(label, dl, ul, ping, outlet, noise, rating)

    order = rng.permutation(len(rows))
    return [rows[int(idx)] for idx in order]


def train_wfc_classifier(
    seed_cafes: List[Dict[str, Any]],
    rng: np.random.Generator,
    save_artifacts: bool = True,
) -> Tuple[RandomForestClassifier, Dict[str, Any]]:
    rows = build_wfc_dataset(seed_cafes, rng)
    if save_artifacts:
        _write_csv(
            DATA_DIR / "wfc_classification_dataset.csv",
            rows,
            WFC_FEATURES + ["wfc_class"],
        )

    X = np.array([[r[feat] for feat in WFC_FEATURES] for r in rows], dtype=float)
    y = np.array([r["wfc_class"] for r in rows])
    X_train, X_test, y_train, y_test = train_test_split(
        X,
        y,
        test_size=0.2,
        stratify=y,
        random_state=RANDOM_SEED,
    )

    clf = RandomForestClassifier(
        n_estimators=120,
        max_depth=12,
        min_samples_leaf=2,
        random_state=RANDOM_SEED,
    )
    clf.fit(X_train, y_train)
    y_pred = clf.predict(X_test)

    acc = float(accuracy_score(y_test, y_pred))
    f1 = float(f1_score(y_test, y_pred, average="macro"))
    importances = {
        feat: round(float(val), 4)
        for feat, val in zip(WFC_FEATURES, clf.feature_importances_)
    }

    model_path = MODELS_DIR / "wfc_classifier.joblib"
    if save_artifacts:
        joblib.dump(clf, model_path, compress=3)

    report = {
        "algorithm": "RandomForestClassifier",
        "artifact": f"models/{model_path.name}",
        "dataset_rows": int(len(rows)),
        "train_samples": int(len(X_train)),
        "test_samples": int(len(X_test)),
        "classes": list(clf.classes_),
        "features": WFC_FEATURES,
        "feature_importances": importances,
        "metrics": {
            "accuracy": round(acc, 4),
            "f1_macro": round(f1, 4),
        },
    }
    return clf, report


# ---------------------------------------------------------------------------
# Model 3: Clustering Karakter Kafe (StandardScaler + KMeans)
# ---------------------------------------------------------------------------
CLUSTER_FEATURES = [
    "download_mbps",
    "outlet_score",
    "noise_level",
    "price_level",
    "rating",
]


def build_clustering_dataset(
    seed_cafes: List[Dict[str, Any]], rng: np.random.Generator
) -> List[Dict[str, Any]]:
    rows: List[Dict[str, Any]] = []

    # Three distinct Semarang cafe archetypes so clusters are semantically crisp
    archetypes = [
        # Hardcore WFC: fast Wi-Fi, abundant outlets, quiet, mid price, strong rating
        ("Hardcore WFC", 60, (105, 16), (4.6, 0.35), (1.7, 0.45), (2.0, 0.30), (4.55, 0.25)),
        # Meeting & Santai: solid Wi-Fi, balanced noise, higher price, high rating
        ("Meeting & Santai", 60, (62, 12), (3.1, 0.45), (2.9, 0.45), (2.85, 0.30), (4.65, 0.20)),
        # Nongkrong Hemat: modest Wi-Fi, fewer outlets, livelier, budget price
        ("Nongkrong Hemat", 60, (24, 9), (2.1, 0.45), (4.3, 0.45), (1.15, 0.30), (3.85, 0.30)),
    ]

    for _, count, dl_p, out_p, noise_p, price_p, rate_p in archetypes:
        for _ in range(count):
            rows.append(
                {
                    "download_mbps": round(float(np.clip(rng.normal(*dl_p), 5.0, 220.0)), 1),
                    "outlet_score": int(np.clip(round(rng.normal(*out_p)), 1, 5)),
                    "noise_level": int(np.clip(round(rng.normal(*noise_p)), 1, 5)),
                    "price_level": int(np.clip(round(rng.normal(*price_p)), 1, 3)),
                    "rating": round(float(np.clip(rng.normal(*rate_p), 2.5, 5.0)), 2),
                }
            )

    # Fold in adapted seed.sql Semarang cafes
    for cafe in seed_cafes:
        if cafe["outlet_score"] >= 4 and cafe["noise_level"] <= 2:
            dl = rng.uniform(80, 125)
            rating = rng.uniform(4.3, 4.8)
        elif cafe["price_level"] >= 3 or cafe["has_meeting_room"]:
            dl = rng.uniform(48, 78)
            rating = rng.uniform(4.4, 4.9)
        else:
            dl = rng.uniform(14, 34)
            rating = rng.uniform(3.6, 4.2)
        rows.append(
            {
                "download_mbps": round(float(dl), 1),
                "outlet_score": cafe["outlet_score"],
                "noise_level": cafe["noise_level"],
                "price_level": cafe["price_level"],
                "rating": round(float(rating), 2),
            }
        )

    order = rng.permutation(len(rows))
    return [rows[int(idx)] for idx in order]


def _map_cluster_labels(centroids_orig: np.ndarray) -> Dict[int, str]:
    """Map 3 KMeans centroids deterministically to descriptive Loka labels."""
    # Columns: [download_mbps, outlet_score, noise_level, price_level, rating]
    remaining = {0, 1, 2}

    # 1. Hardcore WFC: highest normalized speed + outlets
    dl_norm = centroids_orig[:, 0] / max(centroids_orig[:, 0].max(), 1e-6)
    out_norm = centroids_orig[:, 1] / 5.0
    hardcore_id = int(max(remaining, key=lambda idx: dl_norm[idx] + out_norm[idx]))
    remaining.remove(hardcore_id)

    # 2. Nongkrong Hemat: lowest price level among remaining
    hemat_id = int(min(remaining, key=lambda idx: centroids_orig[idx, 3] - 0.15 * centroids_orig[idx, 2]))
    remaining.remove(hemat_id)

    # 3. Meeting & Santai: final remaining cluster
    meeting_id = next(iter(remaining))

    return {
        hardcore_id: "Hardcore WFC",
        meeting_id: "Meeting & Santai",
        hemat_id: "Nongkrong Hemat",
    }


def train_clustering_model(
    seed_cafes: List[Dict[str, Any]],
    rng: np.random.Generator,
    save_artifacts: bool = True,
) -> Tuple[Dict[str, Any], Dict[str, Any]]:
    rows = build_clustering_dataset(seed_cafes, rng)
    if save_artifacts:
        _write_csv(DATA_DIR / "cafe_clustering_dataset.csv", rows, CLUSTER_FEATURES)

    X = np.array([[r[feat] for feat in CLUSTER_FEATURES] for r in rows], dtype=float)
    pipeline = Pipeline(
        [
            ("scaler", StandardScaler()),
            ("kmeans", KMeans(n_clusters=3, n_init=20, random_state=RANDOM_SEED)),
        ]
    )
    pipeline.fit(X)

    scaler: StandardScaler = pipeline.named_steps["scaler"]
    kmeans: KMeans = pipeline.named_steps["kmeans"]
    X_scaled = scaler.transform(X)
    sil_score = float(silhouette_score(X_scaled, kmeans.labels_))

    centroids_orig = scaler.inverse_transform(kmeans.cluster_centers_)
    label_map = _map_cluster_labels(centroids_orig)

    centroid_summary: Dict[str, Dict[str, float]] = {}
    for cid, label in label_map.items():
        centroid_summary[label] = {
            feat: round(float(centroids_orig[cid, col_idx]), 2)
            for col_idx, feat in enumerate(CLUSTER_FEATURES)
        }

    artifact_payload = {
        "pipeline": pipeline,
        "cluster_labels": label_map,
        "feature_names": CLUSTER_FEATURES,
        "centroids": centroid_summary,
    }
    model_path = MODELS_DIR / "cafe_cluster_pipeline.joblib"
    if save_artifacts:
        joblib.dump(artifact_payload, model_path, compress=3)

    report = {
        "algorithm": "StandardScaler + KMeans(n_clusters=3)",
        "artifact": f"models/{model_path.name}",
        "dataset_rows": int(len(rows)),
        "features": CLUSTER_FEATURES,
        "cluster_labels": {str(k): v for k, v in label_map.items()},
        "centroids": centroid_summary,
        "metrics": {
            "silhouette_score": round(sil_score, 4),
        },
    }
    return artifact_payload, report


# ---------------------------------------------------------------------------
# Model 4: Prediksi Jam Terbaik WFC (RandomForestRegressor)
# ---------------------------------------------------------------------------
BEST_TIME_FEATURES = [
    "base_download_mbps",
    "day_of_week",
    "hour",
    "is_weekend",
]


def build_best_time_dataset(rng: np.random.Generator) -> List[Dict[str, Any]]:
    """Generate hourly Semarang cafe crowd & Wi-Fi congestion patterns (hours 7..23)."""
    base_speeds = [15, 25, 35, 50, 65, 80, 100, 120, 150]
    rows: List[Dict[str, Any]] = []

    # Weekday baseline crowd profile (0..100) for hours 7..23
    weekday_crowd = {
        7: 14.0,
        8: 20.0,
        9: 26.0,
        10: 33.0,
        11: 42.0,
        12: 58.0,
        13: 55.0,
        14: 48.0,
        15: 54.0,
        16: 68.0,
        17: 78.0,
        18: 84.0,
        19: 88.0,
        20: 82.0,
        21: 72.0,
        22: 52.0,
        23: 36.0,
    }

    for base_mbps in base_speeds:
        for day in range(7):
            is_weekend = 1 if day >= 5 else 0
            day_boost = 11.0 if is_weekend else (4.0 if day == 4 else 0.0)
            for hour in range(7, 24):
                base_crowd = weekday_crowd[hour] + day_boost
                if is_weekend and 8 <= hour <= 10:
                    base_crowd += 4.0
                if is_weekend and 16 <= hour <= 22:
                    base_crowd += 6.0

                crowd = float(np.clip(base_crowd + rng.normal(0, 2.2), 5.0, 99.0))
                # Higher crowd causes realistic shared-Wi-Fi congestion drop
                congestion_factor = 1.0 - (0.0046 * crowd) + rng.normal(0, 0.015)
                congestion_factor = float(np.clip(congestion_factor, 0.42, 0.99))
                predicted_mbps = float(np.clip(base_mbps * congestion_factor, 2.0, base_mbps))

                rows.append(
                    {
                        "base_download_mbps": float(base_mbps),
                        "day_of_week": int(day),
                        "hour": int(hour),
                        "is_weekend": int(is_weekend),
                        "predicted_mbps": round(predicted_mbps, 2),
                        "crowd_score": round(crowd, 2),
                    }
                )

    return rows


def train_best_time_model(
    rng: np.random.Generator,
    save_artifacts: bool = True,
) -> Tuple[Dict[str, Any], Dict[str, Any]]:
    rows = build_best_time_dataset(rng)
    if save_artifacts:
        _write_csv(
            DATA_DIR / "best_time_regression_dataset.csv",
            rows,
            BEST_TIME_FEATURES + ["predicted_mbps", "crowd_score"],
        )

    X = np.array([[r[feat] for feat in BEST_TIME_FEATURES] for r in rows], dtype=float)
    y_mbps = np.array([r["predicted_mbps"] for r in rows], dtype=float)
    y_crowd = np.array([r["crowd_score"] for r in rows], dtype=float)

    X_train, X_test, ym_train, ym_test, yc_train, yc_test = train_test_split(
        X,
        y_mbps,
        y_crowd,
        test_size=0.2,
        random_state=RANDOM_SEED,
    )

    mbps_reg = RandomForestRegressor(
        n_estimators=120,
        max_depth=14,
        random_state=RANDOM_SEED,
    )
    crowd_reg = RandomForestRegressor(
        n_estimators=120,
        max_depth=14,
        random_state=RANDOM_SEED,
    )
    mbps_reg.fit(X_train, ym_train)
    crowd_reg.fit(X_train, yc_train)

    ym_pred = mbps_reg.predict(X_test)
    yc_pred = crowd_reg.predict(X_test)

    mbps_mae = float(mean_absolute_error(ym_test, ym_pred))
    mbps_r2 = float(r2_score(ym_test, ym_pred))
    crowd_mae = float(mean_absolute_error(yc_test, yc_pred))
    crowd_r2 = float(r2_score(yc_test, yc_pred))

    artifact_payload = {
        "mbps_regressor": mbps_reg,
        "crowd_regressor": crowd_reg,
        "feature_names": BEST_TIME_FEATURES,
    }
    model_path = MODELS_DIR / "best_time_regressor.joblib"
    if save_artifacts:
        joblib.dump(artifact_payload, model_path, compress=3)

    report = {
        "algorithm": "RandomForestRegressor (dual-target: predicted_mbps & crowd_score)",
        "artifact": f"models/{model_path.name}",
        "dataset_rows": int(len(rows)),
        "train_samples": int(len(X_train)),
        "test_samples": int(len(X_test)),
        "features": BEST_TIME_FEATURES,
        "metrics": {
            "mbps_mae": round(mbps_mae, 4),
            "mbps_r2": round(mbps_r2, 4),
            "crowd_mae": round(crowd_mae, 4),
            "crowd_r2": round(crowd_r2, 4),
            "mae": round((mbps_mae + crowd_mae) / 2.0, 4),
            "r2_score": round((mbps_r2 + crowd_r2) / 2.0, 4),
        },
    }
    return artifact_payload, report


def train_models_in_memory(
    seed_cafes: Optional[List[Dict[str, Any]]] = None,
) -> Dict[str, Any]:
    """Train all 4 models entirely in memory (safe for read-only serverless hosts)."""
    rng = np.random.default_rng(RANDOM_SEED)
    cafes = extract_seed_cafes() if seed_cafes is None else seed_cafes

    sentiment_model, sentiment_report = train_sentiment_model(save_artifacts=False)
    wfc_model, wfc_report = train_wfc_classifier(cafes, rng, save_artifacts=False)
    cluster_bundle, cluster_report = train_clustering_model(
        cafes, rng, save_artifacts=False
    )
    best_time_bundle, best_time_report = train_best_time_model(
        rng, save_artifacts=False
    )

    evaluation_report = {
        "generated_at": datetime.now(timezone.utc).isoformat(),
        "seed_cafes_extracted": len(cafes),
        "models": {
            "sentiment": sentiment_report,
            "wfc_class": wfc_report,
            "cluster": cluster_report,
            "best_time": best_time_report,
        },
    }
    return {
        "sentiment_model": sentiment_model,
        "wfc_model": wfc_model,
        "cluster_bundle": cluster_bundle,
        "best_time_bundle": best_time_bundle,
        "evaluation_report": evaluation_report,
    }


def main() -> None:
    DATA_DIR.mkdir(parents=True, exist_ok=True)
    MODELS_DIR.mkdir(parents=True, exist_ok=True)

    rng = np.random.default_rng(RANDOM_SEED)
    seed_cafes = extract_seed_cafes()
    if seed_cafes:
        print(f"[LokaML] Extracted {len(seed_cafes)} cafes from {SEED_SQL_PATH}")
    else:
        print(
            f"[LokaML] seed.sql not found at {SEED_SQL_PATH}, "
            "using built-in Semarang synthetic fallback dataset"
        )

    _, sentiment_report = train_sentiment_model(save_artifacts=True)
    print(
        f"[1/4] Sentiment: accuracy={sentiment_report['metrics']['accuracy']:.4f}, "
        f"f1_macro={sentiment_report['metrics']['f1_macro']:.4f}"
    )

    _, wfc_report = train_wfc_classifier(seed_cafes, rng, save_artifacts=True)
    print(
        f"[2/4] WFC Class: accuracy={wfc_report['metrics']['accuracy']:.4f}, "
        f"f1_macro={wfc_report['metrics']['f1_macro']:.4f}"
    )

    _, cluster_report = train_clustering_model(seed_cafes, rng, save_artifacts=True)
    print(
        f"[3/4] Clustering: silhouette_score={cluster_report['metrics']['silhouette_score']:.4f}, "
        f"labels={cluster_report['cluster_labels']}"
    )

    _, best_time_report = train_best_time_model(rng, save_artifacts=True)
    print(
        f"[4/4] Best Time: mbps_mae={best_time_report['metrics']['mbps_mae']:.3f}, "
        f"mbps_r2={best_time_report['metrics']['mbps_r2']:.4f}, "
        f"crowd_mae={best_time_report['metrics']['crowd_mae']:.3f}, "
        f"crowd_r2={best_time_report['metrics']['crowd_r2']:.4f}"
    )

    report = {
        "generated_at": datetime.now(timezone.utc).isoformat(),
        "seed_cafes_extracted": len(seed_cafes),
        "models": {
            "sentiment": sentiment_report,
            "wfc_class": wfc_report,
            "cluster": cluster_report,
            "best_time": best_time_report,
        },
    }
    REPORT_PATH.write_text(json.dumps(report, indent=2, ensure_ascii=False), encoding="utf-8")
    print(f"[LokaML] Saved evaluation report to {REPORT_PATH}")


if __name__ == "__main__":
    main()
