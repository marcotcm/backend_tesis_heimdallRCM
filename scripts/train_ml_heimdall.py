"""
Script de Generación de Dataset Multi-Régimen y Entrenamiento ML (Heimdall RCM).

Entrena el clasificador XGBoost Multi-Equipo Universal (Bombas, Compresores y Tanques)
para predicción de fallas funcionales en ventana de 48 horas y exporta los artefactos:
- modelo_bomba_inyeccion.pkl
- columnas_modelo.pkl
- dataset_entrenamiento_heimdall_rcm.csv
"""

from datetime import datetime, timedelta
from pathlib import Path
import joblib
import numpy as np
import pandas as pd
from sklearn.metrics import classification_report
import xgboost as xgb

ROOT_DIR = Path(__file__).resolve().parent.parent


def generar_dataset_y_entrenar():
    csv_path = ROOT_DIR / "dataset_entrenamiento_heimdall_rcm.csv"
    model_path = ROOT_DIR / "modelo_bomba_inyeccion.pkl"
    columns_path = ROOT_DIR / "columnas_modelo.pkl"

    print("[1/5] Generando dataset multi-régimen universal (Bombas, Compresores, Tanques)...")
    np.random.seed(42)
    all_dfs = []

    configs = [
        # --- BOMBAS (Sub-régimen 1: Transferencia de Crudo API 610 a 450 PSI como P-401A / P-401B) ---
        {
            "cat_name": "bomba", "n": 2000,
            "is_bomba": 1, "is_compresor": 0, "is_tanque": 0,
            "temp": (62.0, 4.0), "vib": (2.1, 0.35),
            "flp": (95.0, 4.5), "thp": (450.0, 10.0), "amps": (46.0, 2.0),
            "flow": (1250.0, 25.0), "wcut": (8.5, 0.8),
            "psuc": (0.0, 0.0), "pdesc": (450.0, 10.0), "caudal_gas": (0.0, 0.0), "rpm": (3560.0, 12.0),
            "pinterna": (0.0, 0.0), "pvapor": (0.0, 0.0), "nivel": (0.0, 0.0),
            "mode": "bomba_450"
        },
        # --- BOMBAS (Sub-régimen 2: Inyección / Proceso general a 100 PSI) ---
        {
            "cat_name": "bomba", "n": 1500,
            "is_bomba": 1, "is_compresor": 0, "is_tanque": 0,
            "temp": (68.0, 3.5), "vib": (2.1, 0.35),
            "flp": (95.0, 4.0), "thp": (450.0, 12.0), "amps": (48.0, 2.0),
            "flow": (1250.0, 25.0), "wcut": (8.5, 0.8),
            "psuc": (0.0, 0.0), "pdesc": (100.0, 5.0), "caudal_gas": (0.0, 0.0), "rpm": (3560.0, 20.0),
            "pinterna": (0.0, 0.0), "pvapor": (0.0, 0.0), "nivel": (0.0, 0.0),
            "mode": "bomba_100"
        },
        # --- COMPRESORES (Sub-régimen 1: Aire de Instrumentos 125 PSI / 200A como K-201A) ---
        {
            "cat_name": "compresor", "n": 1400,
            "is_bomba": 0, "is_compresor": 1, "is_tanque": 0,
            "temp": (73.0, 3.8), "vib": (2.5, 0.35),
            "flp": (0.0, 0.0), "thp": (0.0, 0.0), "amps": (198.0, 8.5),
            "flow": (0.0, 0.0), "wcut": (0.0, 0.0),
            "psuc": (0.0, 0.0), "pdesc": (124.5, 2.0), "caudal_gas": (0.0, 0.0), "rpm": (0.0, 0.0),
            "pinterna": (0.0, 0.0), "pvapor": (0.0, 0.0), "nivel": (0.0, 0.0),
            "mode": "comp_aire_125"
        },
        # --- COMPRESORES (Sub-régimen 2: Aire Centrífugo 130 PSI / 275A como K-201B) ---
        {
            "cat_name": "compresor", "n": 1400,
            "is_bomba": 0, "is_compresor": 1, "is_tanque": 0,
            "temp": (71.5, 3.8), "vib": (2.3, 0.35),
            "flp": (0.0, 0.0), "thp": (0.0, 0.0), "amps": (272.0, 10.0),
            "flow": (0.0, 0.0), "wcut": (0.0, 0.0),
            "psuc": (0.0, 0.0), "pdesc": (128.5, 2.0), "caudal_gas": (0.0, 0.0), "rpm": (0.0, 0.0),
            "pinterna": (0.0, 0.0), "pvapor": (0.0, 0.0), "nivel": (0.0, 0.0),
            "mode": "comp_aire_130"
        },
        # --- COMPRESORES (Sub-régimen 3: Gas Natural Alta Presión 950 PSI / 115A) ---
        {
            "cat_name": "compresor", "n": 1200,
            "is_bomba": 0, "is_compresor": 1, "is_tanque": 0,
            "temp": (80.0, 4.0), "vib": (2.8, 0.4),
            "flp": (0.0, 0.0), "thp": (0.0, 0.0), "amps": (115.0, 4.5),
            "flow": (0.0, 0.0), "wcut": (0.0, 0.0),
            "psuc": (120.0, 4.5), "pdesc": (950.0, 18.0), "caudal_gas": (85.0, 3.0), "rpm": (11500.0, 60.0),
            "pinterna": (0.0, 0.0), "pvapor": (0.0, 0.0), "nivel": (0.0, 0.0),
            "mode": "comp_gas_950"
        },
        # --- TANQUES (Sub-régimen 1: Tanques con métricas base como TK-101 y TK-104) ---
        {
            "cat_name": "tanque", "n": 1800,
            "is_bomba": 0, "is_compresor": 0, "is_tanque": 1,
            "temp": (35.5, 3.2), "vib": (0.05, 0.02),
            "flp": (0.0, 0.0), "thp": (0.0, 0.0), "amps": (0.0, 0.0),
            "flow": (0.0, 0.0), "wcut": (0.0, 0.0),
            "psuc": (0.0, 0.0), "pdesc": (0.0, 0.0), "caudal_gas": (0.0, 0.0), "rpm": (0.0, 0.0),
            "pinterna": (0.0, 0.0), "pvapor": (0.0, 0.0), "nivel": (0.0, 0.0),
            "mode": "tanque_sql"
        },
        # --- TANQUES (Sub-régimen 2: Tanques presurizados con telemetría extendida) ---
        {
            "cat_name": "tanque", "n": 1500,
            "is_bomba": 0, "is_compresor": 0, "is_tanque": 1,
            "temp": (34.0, 2.5), "vib": (0.08, 0.03),
            "flp": (95.0, 3.0), "thp": (450.0, 10.0), "amps": (0.0, 0.0),
            "flow": (1250.0, 20.0), "wcut": (8.5, 0.6),
            "psuc": (0.0, 0.0), "pdesc": (0.0, 0.0), "caudal_gas": (0.0, 0.0), "rpm": (0.0, 0.0),
            "pinterna": (145.0, 4.0), "pvapor": (110.0, 3.0), "nivel": (72.0, 5.0),
            "mode": "tanque_full"
        }
    ]

    for cfg in configs:
        n = cfg["n"]
        timestamps = [(datetime(2026, 1, 1) + timedelta(hours=i)).strftime("%Y-%m-%d %H:%M:%S") for i in range(n)]

        temp_c = np.random.normal(*cfg["temp"], n).astype(np.float64)
        vib_mm_s = np.clip(np.random.normal(*cfg["vib"], n), 0.0, None).astype(np.float64)

        flp_psi = (np.clip(np.random.normal(*cfg["flp"], n), 0.0, None) if cfg["flp"][0] > 0 else np.zeros(n)).astype(np.float64)
        thp_psi = (np.clip(np.random.normal(*cfg["thp"], n), 0.0, None) if cfg["thp"][0] > 0 else np.zeros(n)).astype(np.float64)
        motor_amps = (np.clip(np.random.normal(*cfg["amps"], n), 0.0, None) if cfg["amps"][0] > 0 else np.zeros(n)).astype(np.float64)
        flow_rate = (np.clip(np.random.normal(*cfg["flow"], n), 0.0, None) if cfg["flow"][0] > 0 else np.zeros(n)).astype(np.float64)
        water_cut = (np.clip(np.random.normal(*cfg["wcut"], n), 0.0, None) if cfg["wcut"][0] > 0 else np.zeros(n)).astype(np.float64)

        psuc_psi = (np.clip(np.random.normal(*cfg["psuc"], n), 0.0, None) if cfg["psuc"][0] > 0 else np.zeros(n)).astype(np.float64)
        pdesc_psi = (np.clip(np.random.normal(*cfg["pdesc"], n), 0.0, None) if cfg["pdesc"][0] > 0 else np.zeros(n)).astype(np.float64)
        caudal_gas = (np.clip(np.random.normal(*cfg["caudal_gas"], n), 0.0, None) if cfg["caudal_gas"][0] > 0 else np.zeros(n)).astype(np.float64)
        vel_rpm = (np.clip(np.random.normal(*cfg["rpm"], n), 0.0, None) if cfg["rpm"][0] > 0 else np.zeros(n)).astype(np.float64)

        pinterna_psi = (np.clip(np.random.normal(*cfg["pinterna"], n), 0.0, None) if cfg["pinterna"][0] > 0 else np.zeros(n)).astype(np.float64)
        pvapor_psi = (np.clip(np.random.normal(*cfg["pvapor"], n), 0.0, None) if cfg["pvapor"][0] > 0 else np.zeros(n)).astype(np.float64)
        nivel_pct = (np.clip(np.random.normal(*cfg["nivel"], n), 0.0, 100.0) if cfg["nivel"][0] > 0 else np.zeros(n)).astype(np.float64)

        op_hours = np.round(np.random.uniform(100.0, 22000.0, n), 1).astype(np.float64)
        prev_failures = np.random.randint(0, 6, n).astype(np.int64)
        days_since_last_failure = np.round(np.random.uniform(0.5, 185.0, n), 2).astype(np.float64)
        days_since_last_maint = np.round(np.random.uniform(0.5, 90.0, n), 2).astype(np.float64)
        downtime_accum = np.round(prev_failures * np.random.uniform(2.0, 16.0, n), 2).astype(np.float64)

        y_target = np.zeros(n, dtype=np.int64)

        # 1. Ventanas de degradación progresiva (24 lecturas previas a la falla funcional)
        fallas_progresivas = list(range(200, n - 60, 320))
        for fp in fallas_progresivas:
            win = 24
            ini = fp - win
            y_target[ini:fp] = 1
            if cfg["is_bomba"] == 1:
                temp_c[ini:fp] += np.linspace(8.0, 32.0, win)
                vib_mm_s[ini:fp] += np.linspace(2.2, 6.5, win)
                motor_amps[ini:fp] += np.linspace(5.0, 15.0, win)
                flow_rate[ini:fp] -= np.linspace(60.0, 350.0, win)
                if cfg["mode"] == "bomba_450":
                    pdesc_psi[ini:fp] -= np.linspace(25.0, 110.0, win)
                    thp_psi[ini:fp] = pdesc_psi[ini:fp]
                    flp_psi[ini:fp] -= np.linspace(5.0, 35.0, win)
                else:
                    thp_psi[ini:fp] += np.linspace(15.0, 95.0, win)
                    pdesc_psi[ini:fp] -= np.linspace(10.0, 55.0, win)
            elif cfg["is_compresor"] == 1:
                temp_c[ini:fp] += np.linspace(9.0, 38.0, win)
                vib_mm_s[ini:fp] += np.linspace(1.8, 6.2, win)
                motor_amps[ini:fp] += np.linspace(18.0, 65.0, win)
                if cfg["mode"] in ["comp_aire_125", "comp_aire_130"]:
                    pdesc_psi[ini:fp] -= np.linspace(6.0, 20.0, win)
                else:
                    pdesc_psi[ini:fp] -= np.linspace(30.0, 180.0, win)
                    psuc_psi[ini:fp] += np.linspace(8.0, 35.0, win)
                    caudal_gas[ini:fp] -= np.linspace(4.0, 22.0, win)
            elif cfg["is_tanque"] == 1:
                temp_c[ini:fp] = np.linspace(45.5, 65.0, win)
                if cfg["mode"] == "tanque_full":
                    pinterna_psi[ini:fp] += np.linspace(18.0, 85.0, win)
                    pvapor_psi[ini:fp] += np.linspace(15.0, 65.0, win)
                    nivel_pct[ini:fp] = np.clip(nivel_pct[ini:fp] + np.linspace(10.0, 24.0, win), 0.0, 100.0)

        # 2. Picos súbitos individuales + Estado post-disparo (LOTO)
        picos_subitos = list(range(40, n - 15, 28))
        for idx_s, idx_pico in enumerate(picos_subitos):
            if y_target[idx_pico] == 1:
                continue
            dur = int(np.random.choice([1, 1, 2]))
            fin_p = min(idx_pico + dur, n)
            m_len = fin_p - idx_pico
            y_target[idx_pico:fin_p] = 1
            if cfg["is_bomba"] == 1:
                temp_c[idx_pico:fin_p] = np.random.uniform(78.0, 110.0, m_len)
                vib_mm_s[idx_pico:fin_p] = np.random.uniform(4.6, 11.5, m_len)
                motor_amps[idx_pico:fin_p] = np.random.uniform(54.0, 68.0, m_len)
                flow_rate[idx_pico:fin_p] = np.random.uniform(800.0, 1190.0, m_len)
                if cfg["mode"] == "bomba_450":
                    pdesc_psi[idx_pico:fin_p] = np.random.uniform(320.0, 438.0, m_len)
                    thp_psi[idx_pico:fin_p] = pdesc_psi[idx_pico:fin_p]
                    flp_psi[idx_pico:fin_p] = np.random.uniform(52.0, 101.0, m_len)
                else:
                    pdesc_psi[idx_pico:fin_p] = np.random.uniform(40.0, 82.0, m_len)
                    thp_psi[idx_pico:fin_p] = np.random.uniform(485.0, 560.0, m_len)
            elif cfg["is_compresor"] == 1:
                temp_c[idx_pico:fin_p] = np.random.uniform(83.0, 130.0, m_len)
                vib_mm_s[idx_pico:fin_p] = np.random.uniform(4.1, 12.0, m_len)
                if cfg["mode"] == "comp_aire_125":
                    motor_amps[idx_pico:fin_p] = np.random.uniform(235.0, 275.0, m_len)
                    pdesc_psi[idx_pico:fin_p] = np.random.uniform(104.0, 118.0, m_len)
                elif cfg["mode"] == "comp_aire_130":
                    motor_amps[idx_pico:fin_p] = np.random.uniform(294.0, 355.0, m_len)
                    pdesc_psi[idx_pico:fin_p] = np.random.uniform(108.0, 127.5, m_len)
                else:
                    motor_amps[idx_pico:fin_p] = np.random.uniform(128.0, 160.0, m_len)
                    pdesc_psi[idx_pico:fin_p] = np.random.uniform(720.0, 885.0, m_len)

                # Simulación de bloqueo LOTO / Parada inmediata post-falla (como K-201B)
                if idx_s % 3 == 0 and fin_p + 2 < n:
                    y_target[fin_p:fin_p + 2] = 1
                    temp_c[fin_p:fin_p + 2] = 34.5
                    vib_mm_s[fin_p:fin_p + 2] = 0.0
                    motor_amps[fin_p:fin_p + 2] = 0.0
                    pdesc_psi[fin_p:fin_p + 2] = 0.0
                    psuc_psi[fin_p:fin_p + 2] = 0.0
            elif cfg["is_tanque"] == 1:
                temp_c[idx_pico:fin_p] = np.random.uniform(44.0, 75.0, m_len)
                if cfg["mode"] == "tanque_full":
                    pinterna_psi[idx_pico:fin_p] = np.random.uniform(170.0, 245.0, m_len)
                    pvapor_psi[idx_pico:fin_p] = np.random.uniform(130.0, 185.0, m_len)
                    nivel_pct[idx_pico:fin_p] = np.random.uniform(87.0, 99.0, m_len)
                else:
                    vib_mm_s[idx_pico:fin_p] = np.random.choice([0.05, 1.5, 3.5], m_len)

        df_cat = pd.DataFrame({
            "recorded_at": timestamps,
            "equipment_category": cfg["cat_name"],
            "is_bomba": int(cfg["is_bomba"]),
            "is_compresor": int(cfg["is_compresor"]),
            "is_tanque": int(cfg["is_tanque"]),
            "temperature_celsius": np.round(temp_c, 2),
            "vibration_mm_s": np.round(vib_mm_s, 2),
            "operating_hours": op_hours,
            "flpPsi": np.round(flp_psi, 2),
            "thpPsi": np.round(thp_psi, 2),
            "motorAmps": np.round(motor_amps, 2),
            "flowRateBpd": np.round(flow_rate, 2),
            "waterCutPercent": np.round(water_cut, 2),
            "presion_succion_psi": np.round(psuc_psi, 2),
            "presion_descarga_psi": np.round(pdesc_psi, 2),
            "caudal_mmscfd": np.round(caudal_gas, 2),
            "velocidad_rpm": np.round(vel_rpm, 2),
            "internal_pressure_psi": np.round(pinterna_psi, 2),
            "vapor_pressure_psi": np.round(pvapor_psi, 2),
            "liquid_level_percentage": np.round(nivel_pct, 2),
            "prev_failures_count": prev_failures,
            "days_since_last_failure": days_since_last_failure,
            "days_since_last_maint": days_since_last_maint,
            "historical_downtime_hours": downtime_accum,
            "target_falla_48h": y_target
        })

        ventanas = [
            "temperature_celsius", "vibration_mm_s", "motorAmps",
            "flowRateBpd", "presion_descarga_psi", "internal_pressure_psi"
        ]
        for col in ventanas:
            df_cat[f"{col}_media_12h"] = df_cat[col].rolling(window=12, min_periods=1).mean().round(2)
            df_cat[f"{col}_std_12h"] = df_cat[col].rolling(window=12, min_periods=1).std().fillna(0.0).round(2)
            df_cat[f"{col}_delta"] = df_cat[col].diff().fillna(0.0).round(2)

        all_dfs.append(df_cat)

    df_final = pd.concat(all_dfs, ignore_index=True)

    try:
        df_final.to_csv(csv_path, index=False, encoding="utf-8")
        print(f"[+] Dataset limpio '{csv_path.name}' generado con {len(df_final)} filas.")
    except Exception as e:
        print(f"[!] Aviso: No se pudo exportar el CSV a disco ({e}), continuando entrenamiento en memoria con {len(df_final)} filas...")

    print("[2/5] Preparando matriz de características y partición balanceada por tipo de máquina...")
    columnas_excluidas = ["recorded_at", "equipment_category", "target_falla_48h"]
    features = [col for col in df_final.columns if col not in columnas_excluidas]

    train_idx, test_idx = [], []
    for cat in ["bomba", "compresor", "tanque"]:
        idx = df_final[df_final["equipment_category"] == cat].index.tolist()
        split_point = int(len(idx) * 0.8)
        train_idx.extend(idx[:split_point])
        test_idx.extend(idx[split_point:])

    X_train = df_final.loc[train_idx, features].astype(np.float64)
    y_train = df_final.loc[train_idx, "target_falla_48h"].astype(np.int64)
    X_test = df_final.loc[test_idx, features].astype(np.float64)
    y_test = df_final.loc[test_idx, "target_falla_48h"].astype(np.int64)

    peso_clase = float((y_train == 0).sum()) / float(max((y_train == 1).sum(), 1))

    print("[3/5] Entrenando modelo XGBoost Multi-Equipo Universal...")
    modelo = xgb.XGBClassifier(
        n_estimators=240,
        max_depth=6,
        learning_rate=0.05,
        subsample=0.85,
        colsample_bytree=0.85,
        scale_pos_weight=peso_clase,
        eval_metric="logloss",
        random_state=42
    )

    modelo.fit(X_train, y_train)

    print("\n[4/5] Evaluación del Modelo:")
    predicciones = modelo.predict(X_test)
    print(classification_report(y_test, predicciones))

    print("[5/5] Guardando artefactos PKL...")
    joblib.dump(modelo, model_path)
    joblib.dump(features, columns_path)
    print(f"[+] Archivos '{model_path.name}' y '{columns_path.name}' actualizados con éxito en {ROOT_DIR}.")


if __name__ == "__main__":
    generar_dataset_y_entrenar()
