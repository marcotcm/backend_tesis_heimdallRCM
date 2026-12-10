# Heimdall RCM — Backend API de Confiabilidad Industrial, SCADA e IA Predictiva

![Python](https://img.shields.io/badge/Python-3.12-3776AB?logo=python&logoColor=white)
![FastAPI](https://img.shields.io/badge/FastAPI-0.139-009688?logo=fastapi&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-Async%20SQLAlchemy%202.0-4169E1?logo=postgresql&logoColor=white)
![Supabase](https://img.shields.io/badge/Supabase-Auth%20%26%20JWT-3ECF8E?logo=supabase&logoColor=white)
![XGBoost](https://img.shields.io/badge/Machine%20Learning-XGBoost-EB5B00)
![Google Gemini](https://img.shields.io/badge/GenAI-Google%20Gemini%20SDK-8E75B2?logo=googlegemini&logoColor=white)
![ISA-18.2](https://img.shields.io/badge/SCADA-ISA--18.2%20%26%20Digital%20Twin-0EA5E9)

Backend RESTful y en tiempo real (WebSockets + Edge IoT + Push) diseñado para la **Gestión de Activos Industriales, Mantenimiento Centrado en Confiabilidad (RCM), Gemelo Digital SCADA y Diagnóstico Predictivo Adaptativo**. Construido sobre **FastAPI**, **SQLAlchemy 2.0 Asíncrono**, **PostgreSQL / Supabase**, **XGBoost** y **Google Gemini**, alineado con los estándares internacionales **SAE JA1011**, **ISO 14224**, **ISO 10816-3** e **ISA-18.2**.

---

## Tabla de Contenidos

- [Características Principales](#características-principales)
- [Arquitectura Híbrida del Sistema](#arquitectura-híbrida-del-sistema)
- [Stack Tecnológico](#stack-tecnológico)
- [Estructura del Proyecto](#estructura-del-proyecto)
- [Requisitos Previos](#requisitos-previos)
- [Instalación y Puesta en Marcha](#instalación-y-puesta-en-marcha)
- [Variables de Entorno](#variables-de-entorno)
- [Modelo de Machine Learning y Agente Edge IoT](#modelo-de-machine-learning-y-agente-edge-iot)
- [Seguridad y Control de Acceso (RBAC)](#seguridad-y-control-de-acceso-rbac)
- [Referencia Completa de Endpoints](#referencia-completa-de-endpoints)
- [Consideraciones para Producción](#consideraciones-para-producción)

---

## Características Principales

- **Jerarquía Taxonómica (ISO 14224):** Clasificación estructurada en cuatro niveles (`planta` → `sistema` → `subsistema` → `componente`) con protección referencial ante bajas.
- **Gestión Integral de Activos:** Inventario maestro de equipos (`Rotativo`, `Estatico`, `Electrico`, `Instrumentacion`), control de tiempo de uso, especificaciones técnicas dinámicas en `JSONB` e **importación/exportación masiva transaccional** en formatos `.xlsx` y `.csv`.
- **Ingesta Industrial IoT, Series Temporales y Agente Edge:** Endpoint de alta frecuencia (`/metricas/iot-ingest` con soporte Machine-to-Machine `X-IoT-Key`), rollups horarios pre-agregados (`24h`, `7d`, `30d`) y un **Agente Edge Local (`edge-agent/`)** para OPC-UA / Modbus TCP con cola *Store-and-Forward* en SQLite ante caídas de red.
- **Gemelo Digital en Tiempo Real y Consola SCADA (ISA-18.2):**
  - Streaming en vivo por WebSocket (`/gemelo-live/ws`), topología P&ID personalizada nodo-a-nodo, **Simulador What-If en cascada** no destructivo y emisión de consignas SCADA (válvulas, RPM, presión, modo AUTO/MANUAL).
  - Máquina de estados de **Alarmas Industriales ISA-18.2** (`/alarmas`) con prioridades `P1_CRITICAL` a `P4_LOW`, reconocimiento (`ACK`), silenciamiento temporal (`Shelve`) y conteo de recurrencias.
- **Confiabilidad RCM, Criticidad, AMEF y KPIs (MTBF / MTTR / Disponibilidad):** Evaluaciones de criticidad multicriterio, estudios **FMEA / AMEF** (SAE JA1011) y cálculo ejecutivo de **MTBF**, **MTTR** y **Disponibilidad Inherente (%)** en el Dashboard.
- **Almacén MRO, Repuestos y Costos Operativos:** Catálogo de repuestos (`spare_parts`), alertas de stock mínimo, consumo directo en Órdenes de Trabajo con *snapshot* histórico de costo unitario y consolidación mensual de costos de mano de obra, repuestos y lucro cesante por parada (`downtime`).
- **Motor Predictivo Híbrido de Dos Capas (ML + GenAI):**
  1. **Capa 1 — Estadística (XGBoost):** Clasificador multi-régimen (bombas, compresores y tanques) sobre 42 características temporales que estima probabilidad de falla a 48h y habilita el **Radar Global de Riesgo de Planta**.
  2. **Capa 2 — Cognitiva y Prescriptiva (Google Gemini + Contingencia Determinista):** Diagnósticos de causa raíz y planes prescriptivos estructurados (tareas, repuestos, roles técnicos y protocolos HSE/LOTO), con failover determinista sobre datos reales.
- **Aprendizaje Experto (*Human-in-the-Loop*) y Copiloto Multimodal RCM (`/chatbot`):** Bandeja de auditoría/correcciones expertas y asistente conversacional multimodal capaz de analizar fotografías industriales y **crear Órdenes de Trabajo o Planes de Mantenimiento reales con 1 clic**.
- **Notificaciones Omnicanal en Tiempo Real:** Difusión simultánea mediante **WebSockets** (`/notificaciones/ws`) y **Expo Push Notifications** para dispositivos móviles Android/iOS con limpieza automática de tokens inactivos.

---

## Arquitectura Híbrida del Sistema

```mermaid
flowchart LR
    subgraph Campo["Planta / Edge"]
        Edge["Edge Agent (OPC-UA / Modbus + SQLite Buffer)"]
    end

    subgraph Clientes["Clientes"]
        Web["Panel Web RCM & Sala SCADA"]
        Mobile["App Móvil (Expo)"]
    end

    subgraph API["FastAPI Backend (/api/v1)"]
        Auth["Seguridad JWT, RBAC & X-IoT-Key"]
        Core["Servicios RCM, MRO & Alarmas ISA-18.2"]
        TwinHub["Realtime Digital Twin WS Hub"]
        NotifWS["Notificaciones WS & BackgroundTasks"]
    end

    subgraph IA["Motor Inteligente Heimdall"]
        ML["Capa 1: XGBoost Multi-Equipo (.pkl)"]
        LLM["Capa 2: Google Gemini + Cascada HA"]
        Fallback["Motor Determinista de Contingencia"]
        Copilot["Copiloto Multimodal RCM"]
    end

    subgraph Datos["Infraestructura & Persistencia"]
        PG[("PostgreSQL (18 Tablas + Rollups Horarios)")]
        SB["Supabase Auth"]
        Expo["Expo Push API"]
    end

    Edge -->|Batch IoT X-IoT-Key| API
    Web <-->|REST / WebSocket| API
    Mobile <-->|REST / WebSocket| API
    Auth <--> SB
    Core <--> PG
    Core --> TwinHub
    Core --> NotifWS
    NotifWS --> ML
    ML --> LLM
    LLM -.->|Failover| Fallback
    Copilot <--> ML
    Copilot <--> LLM
    Copilot <--> PG
    NotifWS --> Expo
    Expo --> Mobile
```

---

## Stack Tecnológico

| Capa | Tecnología | Propósito |
| --- | --- | --- |
| **Framework Web** | FastAPI `0.139` + Uvicorn `0.51` | API REST asíncrona, canales WebSocket y documentación OpenAPI |
| **ORM y Base de Datos** | SQLAlchemy `2.0` (`asyncpg`) + PostgreSQL | Persistencia asíncrona de 18 entidades + rollups horarios con pool persistente |
| **Autenticación** | Supabase Auth + `PyJWT` + `X-IoT-Key` | Sesiones JWT de usuario, RBAC por rol y autenticación M2M para pasarelas Edge |
| **Machine Learning** | `XGBoost`, `scikit-learn`, `pandas`, `numpy`, `joblib` | Inferencia estadística de falla a 48h, radar de planta y simulador What-If |
| **IA Generativa** | `google-genai` (Google Gemini SDK) | Diagnóstico cognitivo, generación prescriptiva de planes y chatbot multimodal |
| **SCADA & Tiempo Real** | FastAPI WebSockets + ISA-18.2 Engine | Streaming de Gemelo Digital, consola de alarmas industriales y notificaciones |
| **Notificaciones Push** | `httpx` + Expo Push API | Alertas críticas en dispositivos móviles Android/iOS |
| **Reportes y Lotes** | `openpyxl` + `csv` | Importación transaccional y exportación de activos en Excel (`.xlsx`) y CSV |

---

## Estructura del Proyecto

```text
backend_tesis/
├── api/
│   └── v1/
│       ├── api.py                         # Enrutador maestro (/api/v1)
│       └── endpoints/                     # 20 controladores REST y WebSocket
├── core/
│   ├── config.py                          # Variables de entorno tipadas (Pydantic Settings)
│   └── security.py                        # Validación JWT de Supabase y guardas RBAC
├── crud/                                  # Capa de persistencia, KPIs MTBF/MTTR y consultas SQLAlchemy
├── db/
│   ├── schema.sql                         # Script DDL integral PostgreSQL / Supabase (18 tablas)
│   ├── session.py                         # Motor asíncrono y pool de conexiones PostgreSQL
│   └── supabaseR.py                       # Cliente administrativo de Supabase
├── edge-agent/                            # Agente contenedorizado Edge IoT (Store-and-Forward SQLite)
├── migrations/
│   └── sql/                               # Migraciones aditivas idempotentes (MRO Costos e ISA-18.2)
├── models/                                # Modelos ORM declarativos (SQLAlchemy 2.0)
├── schemas/                               # Contratos de validación y serialización Pydantic
├── scripts/
│   └── train_ml_heimdall.py               # Pipeline reproducible de entrenamiento ML (XGBoost)
├── services/                              # Reglas de negocio, Gemelo Digital, MRO, ISA-18.2, IA y Chatbot
├── columnas_modelo.pkl                    # Vector de 42 características esperadas por el modelo ML
├── modelo_bomba_inyeccion.pkl             # Clasificador XGBoost multi-equipo preentrenado
├── plantilla_prueba_carga_equipos.csv     # Plantilla de ejemplo para carga masiva (/equipos/bulk)
├── .env.example                           # Plantilla segura de variables de entorno
├── .gitignore                             # Reglas de exclusión de Git
├── .dockerignore                          # Reglas de exclusión para imágenes Docker
├── main.py                                # Punto de entrada FastAPI, middlewares y health checks
└── requirements.txt                       # Dependencias del backend
```

---

## Requisitos Previos

1. **Python 3.12+** instalado.
2. **Proyecto en Supabase** (o instancia PostgreSQL 15+) accesible con `postgresql+asyncpg://...`.
3. **Esquema de Base de Datos:**
   - Para una base de datos nueva: ejecutar [`db/schema.sql`](./db/schema.sql) en el editor SQL de Supabase.
   - Para actualizar una base de datos existente: ejecutar los scripts idempotentes en [`migrations/sql/001_enterprise_mro_costs.sql`](./migrations/sql/001_enterprise_mro_costs.sql) y [`migrations/sql/002_isa18_alarms_and_rollups.sql`](./migrations/sql/002_isa18_alarms_and_rollups.sql).
4. **Clave de API de Google Gemini (`GEMINI_API_KEY`)** para la capa cognitiva y el chatbot RCM.

---

## Instalación y Puesta en Marcha

### 1. Clonar el repositorio

```bash
git clone https://github.com/marcotcm/backend_tesis.git
cd backend_tesis
```

### 2. Crear y activar el entorno virtual

**En Windows (PowerShell):**

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

**En Linux / macOS:**

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

### 3. Configurar variables de entorno

```powershell
Copy-Item .env.example .env
```

Edita `.env` con las credenciales de tu proyecto Supabase y Google Gemini.

### 4. Iniciar el servidor de desarrollo

```bash
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

| Recurso | URL Local | Descripción |
| --- | --- | --- |
| **Swagger UI** | `http://127.0.0.1:8000/docs` | Documentación interactiva OpenAPI |
| **ReDoc** | `http://127.0.0.1:8000/redoc` | Especificación técnica navegable |
| **Health Básico** | `http://127.0.0.1:8000/` | Verificación rápida de estado y versión |
| **Health Integral** | `http://127.0.0.1:8000/health` | Sondeo activo de PostgreSQL (`SELECT 1`) y Supabase Admin |

---

## Variables de Entorno

Definidas en [`.env.example`](./.env.example) y validadas por [`core/config.py`](./core/config.py):

| Variable | Requerida | Descripción |
| --- | --- | --- |
| `DATABASE_URL` | Sí | Cadena asíncrona PostgreSQL (`postgresql+asyncpg://usuario:clave@host:5432/db`) |
| `SUPABASE_URL` | Sí | URL base del proyecto Supabase (`https://<project-ref>.supabase.co`) |
| `SUPABASE_ANON_KEY` | Sí | Clave pública (`anon`) de Supabase |
| `SUPABASE_SERVICE_ROLE_KEY` | Sí | Clave administrativa (`service_role`) de Supabase (**exclusiva del servidor**) |
| `SUPABASE_JWT_SECRET` | Sí | Secreto JWT del proyecto Supabase |
| `GEMINI_API_KEY` | Recomendada | Clave de Google Gemini para análisis predictivo cognitivo y chatbot multimodal |
| `IOT_INGEST_API_KEY` | Opcional | Clave M2M (`X-IoT-Key`) para autorizar gateways Edge IoT en `/api/v1/metricas/iot-ingest` |

---

## Modelo de Machine Learning y Agente Edge IoT

### Reentrenamiento del Modelo XGBoost

El repositorio incluye los artefactos preentrenados `modelo_bomba_inyeccion.pkl` y `columnas_modelo.pkl` (42 características multi-equipo para bombas, compresores y tanques). Para regenerar el dataset y reentrenar el modelo:

```bash
python scripts/train_ml_heimdall.py
```

### Agente Edge Local (`edge-agent/`)

En [`edge-agent/`](./edge-agent/README.md) se incluye un colector contenedorizado ligero con buffer local SQLite (*Store-and-Forward*) para transmitir telemetría de planta hacia `/api/v1/metricas/iot-ingest` sin pérdida de paquetes ante cortes de conectividad.

---

## Seguridad y Control de Acceso (RBAC)

El sistema emplea tokens **Bearer JWT** de Supabase Auth y tres roles operativos en `public.users`:

- **`admin` (Administrador):** Gestión completa de usuarios, purga física de registros, auditoría global de notificaciones y tokens push.
- **`rcm_engineer` (Ingeniero RCM):** Gestión de activos, taxonomía, almacén MRO, telemetría, alarmas ISA-18.2, FMEA, criticidad, órdenes de trabajo, análisis IA y correcciones expertas.
- **`technical_auditor` (Auditor Técnico):** Supervisión de personal, auditoría de fallas e historiales de mantenimiento, emisión de notificaciones globales.

---

## Referencia Completa de Endpoints

Todas las rutas de negocio se agrupan bajo **`/api/v1`**.

### 1. Usuarios y Tokens Push — `/api/v1/usuarios`

| Método | Ruta | Permiso | Descripción |
| --- | --- | --- | --- |
| `POST` | `/registro` | Público | Registra usuario en Supabase Auth y perfil técnico en PostgreSQL |
| `POST` | `/login` | Público | Autentica credenciales y devuelve `access_token`, `refresh_token` y perfil |
| `POST` | `/refresh` | Público | Renueva sesión mediante `refresh_token` |
| `POST` | `/recuperar-contrasena` | Público | Dispara correo de recuperación en Supabase Auth |
| `POST` | `/actualizar-contrasena` | Bearer Temporal | Actualiza la contraseña con token de recuperación |
| `GET` | `/me` | Autenticado | Ficha técnica del usuario en sesión |
| `GET` | `/` | `admin`, `technical_auditor` | Listado paginado de usuarios activos |
| `GET` | `/buscar?nombre=...` | Autenticado | Búsqueda parcial por nombre o apellido |
| `GET` | `/buscar-email?email=...` | Autenticado | Consulta usuario activo por correo exacto |
| `GET` | `/{id}` | Autenticado | Consulta usuario por UUID |
| `PATCH` | `/{id}` | Propietario o `admin` | Actualiza perfil técnico |
| `DELETE` | `/{id}` | Propietario o `admin` | Baja lógica y revocación en Supabase Auth |
| `POST` | `/me/push-tokens` | JWT Verificado Supabase | Registra o reactiva token Expo Push del dispositivo |
| `GET` | `/me/push-tokens` | JWT Verificado Supabase | Lista tokens propios enmascarados |
| `DELETE` | `/me/push-tokens` | JWT Verificado Supabase | Desactiva token Expo Push del dispositivo |
| `GET` | `/push-tokens` | Exclusivo `admin` | Auditoría global de tokens push |

### 2. Taxonomía (ISO 14224) y Equipos — `/api/v1/taxonomia` y `/api/v1/equipos`

| Método | Ruta Completa | Permiso | Descripción |
| --- | --- | --- | --- |
| `POST` / `GET` | `/api/v1/taxonomia/` | Autenticado | Crea o lista categorías (`planta`, `sistema`, `subsistema`, `componente`) |
| `GET` / `PATCH` / `DELETE` | `/api/v1/taxonomia/{id}` | Autenticado | Consulta, edita o aplica baja lógica sin dependencias activas |
| `POST` / `GET` | `/api/v1/equipos/` | Autenticado | Crea activo o lista inventario (filtrable por `taxonomy_id`) |
| `GET` / `PATCH` / `DELETE` | `/api/v1/equipos/{id}` | Autenticado | Consulta, actualiza o da de baja lógicamente un equipo |
| `PATCH` | `/api/v1/equipos/{id}/tiempo-uso` | Autenticado | Suma (`add`), resta (`subtract`) o fija (`set`) tiempo operativo |
| `POST` | `/api/v1/equipos/bulk` | Autenticado | Importación masiva transaccional desde `.csv` o `.xlsx` |
| `GET` | `/api/v1/equipos/export` | Autenticado | Exportación de equipos en `.xlsx` o `.csv` (UTF-8 BOM) |

### 3. Telemetría, Ingesta IoT y Alarmas ISA-18.2 — `/api/v1/metricas` y `/api/v1/alarmas`

| Método | Ruta Completa | Permiso | Descripción |
| --- | --- | --- | --- |
| `POST` | `/api/v1/metricas/iot-ingest` | Bearer JWT o `X-IoT-Key` | Ingesta industrial en lote (hasta 200 lecturas por TAG), actualiza rollups, alarmas ISA-18.2 y streaming SCADA |
| `POST` / `GET` | `/api/v1/metricas/` | Autenticado | Registra lectura individual (con análisis IA en background) o lista historial global |
| `GET` | `/api/v1/metricas/equipo/{id}` | Autenticado | Historial paginado de lecturas de un equipo |
| `GET` | `/api/v1/metricas/equipo/{id}/serie-temporal` | Autenticado | Serie temporal horaria pre-agregada (`range=24h\|7d\|30d`) |
| `GET` | `/api/v1/metricas/usuario/{user_id}` | Autenticado | Lecturas registradas por un técnico |
| `GET` | `/api/v1/metricas/buscar/fecha` | Autenticado | Filtra métricas por ventana ISO 8601 |
| `GET` / `PATCH` / `DELETE` | `/api/v1/metricas/{id}` | Autenticado / `admin` | Detalle, edición de notas o purga (`admin`) |
| `GET` | `/api/v1/alarmas/` | Autenticado | Lista alarmas ISA-18.2 por estado, prioridad o equipo |
| `GET` | `/api/v1/alarmas/resumen` | Autenticado | Conteos agregados de consola ISA-18.2 |
| `POST` | `/api/v1/alarmas/{alarm_id}/ack` | Autenticado | Reconoce (`ACK`) una alarma activa registrando operador y notas |
| `POST` | `/api/v1/alarmas/{alarm_id}/shelve` | Autenticado | Silencia temporalmente (`Shelve`) una alarma |

### 4. Mantenimientos, Órdenes de Trabajo y Almacén MRO — `/api/v1/mantenimientos`, `/api/v1/ordenes`, `/api/v1/repuestos`

| Método | Ruta Completa | Permiso | Descripción |
| --- | --- | --- | --- |
| `POST` / `GET` | `/api/v1/mantenimientos/` | Autenticado | Crea o lista planes (`Preventivo`, `Predictivo`, `Correctivo`, `Adaptativo (IA)`) |
| `GET` / `PATCH` / `DELETE` | `/api/v1/mantenimientos/{id}` | Autenticado | Consulta, actualiza o desactiva lógicamente un plan |
| `POST` / `GET` | `/api/v1/ordenes/` | Autenticado | Crea o lista Órdenes de Trabajo (incluye costos HH, repuestos y paro) |
| `GET` | `/api/v1/ordenes/estado/{status}` | Autenticado | Filtra OTs por estado Kanban (`Pendiente`, `En Proceso`, `Terminado`, `Cancelado`) |
| `GET` | `/api/v1/ordenes/mantenimiento/{id}` | Autenticado | Historial de OTs asociadas a un plan |
| `GET` | `/api/v1/ordenes/asignado/{user_id}` | Autenticado | OTs asignadas a un técnico |
| `GET` | `/api/v1/ordenes/creado-por/{user_id}` | Autenticado | OTs creadas por un planificador |
| `GET` / `PATCH` / `DELETE` | `/api/v1/ordenes/{id}` | Autenticado | Detalle, cambio de estado/costos o anulación lógica (`Cancelado`) |
| `GET` / `POST` | `/api/v1/ordenes/{wo_id}/repuestos` | Autenticado | Lista o consume repuestos del almacén MRO descontando stock |
| `DELETE` | `/api/v1/ordenes/{wo_id}/repuestos/{usage_id}` | Autenticado | Revierte consumo de repuesto y reintegra inventario |
| `GET` / `POST` | `/api/v1/repuestos/` | Autenticado | Lista catálogo MRO (filtro SKU, categoría, bajo stock) o crea repuesto |
| `GET` | `/api/v1/repuestos/resumen` | Autenticado | Valorización e indicadores del almacén MRO |
| `PUT` / `DELETE` | `/api/v1/repuestos/{part_id}` | Autenticado | Actualiza ficha o desactiva repuesto |
| `PATCH` | `/api/v1/repuestos/{part_id}/stock` | Autenticado | Ajuste auditado de inventario |

### 5. Fallas, Historial de Ejecución, Criticidad y FMEA — `/api/v1/fallas`, `/api/v1/historial-mantenimientos`, `/api/v1/criticidad`, `/api/v1/fmea`

| Módulo | Rutas Principales | Permiso | Descripción |
| --- | --- | --- | --- |
| **Fallas** | `POST/GET /fallas/`, `/equipo/{id}`, `/reportado-por/{id}`, `/buscar/fecha`, `GET/PATCH/DELETE /{id}` | Autenticado (`DELETE` solo `admin`) | Bitácora de paradas no programadas, modos de falla y `downtime_hours` |
| **Historial Mant.** | `POST/GET /historial-mantenimientos/`, `/equipo/{id}`, `/tecnico/{id}`, `/orden-trabajo/{id}`, `/falla/{id}`, `/buscar/fecha`, `GET/PATCH/DELETE /{id}` | Autenticado (`DELETE` solo `admin`) | Actas inmutables de trabajos ejecutados, partes y métricas de entrada/salida |
| **Criticidad** | `POST/GET /criticidad/`, `GET/PATCH /criticidad/{id}` | Autenticado | Matriz de impacto (seguridad, ambiente, operación, costo), RPN y nivel |
| **FMEA / AMEF** | `POST/GET /fmea/`, `GET/PATCH /fmea/{id}` | Autenticado | Estudios AMEF con causas raíz, efectos, controles y acciones recomendadas |

### 6. Motor Predictivo IA, Gemelo Digital y Auditoría — `/api/v1/ai-predictivo`, `/api/v1/gemelo-live`, `/api/v1/recomendaciones`, `/api/v1/correcciones`

| Método / Proto | Ruta Completa | Permiso | Descripción |
| --- | --- | --- | --- |
| `POST` | `/api/v1/ai-predictivo/analizar-equipo/{id}` | Autenticado | Inferencia híbrida XGBoost + Google Gemini con failover automático |
| `POST` | `/api/v1/ai-predictivo/generar-plan/{id}` | Autenticado | Diseña plan prescriptivo estructurado y lo registra para auditoría |
| `POST` | `/api/v1/ai-predictivo/analizar-equipo-contingencia/{id}` | Autenticado | Diagnóstico determinista con telemetría real + ML |
| `POST` | `/api/v1/ai-predictivo/generar-plan-contingencia/{id}` | Autenticado | Plan prescriptivo determinista de respaldo |
| `GET` | `/api/v1/ai-predictivo/riesgo-planta` | Autenticado | Radar global de riesgo ML en toda la planta |
| `POST` | `/api/v1/ai-predictivo/planes-planta` | Autenticado | Generación masiva de planes para activos en alerta |
| `GET` | `/api/v1/ai-predictivo/gemelo-digital` | Autenticado | Estado vivo del Gemelo Digital (telemetría, riesgo ML, P&ID y OTs) |
| `PUT` | `/api/v1/ai-predictivo/gemelo-digital/topologia` | Autenticado | Guarda coordenadas y enlaces nodo-a-nodo del diagrama P&ID |
| `POST` | `/api/v1/ai-predictivo/gemelo-digital/simular` | Autenticado | Simulador *What-If* en cascada en memoria (no destructivo) |
| `POST` | `/api/v1/ai-predictivo/gemelo-digital/consigna/{id}` | Autenticado | Aplica consignas operativas SCADA a un activo |
| `WS` | `/api/v1/gemelo-live/ws` | Token Query | Stream WebSocket en tiempo real para Sala de Control SCADA |
| `POST/GET/PATCH` | `/api/v1/recomendaciones/...` y `/{id}/status` | Autenticado | Bandeja de recomendaciones IA (`Pendiente`, `Aceptada`, `Rechazada`) |
| `POST/GET/PATCH` | `/api/v1/correcciones/...` | Autenticado | Retroalimentación experta humana (*Human-in-the-Loop*) |

### 7. Copiloto Multimodal RCM, Notificaciones y Dashboard — `/api/v1/chatbot`, `/api/v1/notificaciones`, `/api/v1/dashboard`

| Método / Proto | Ruta Completa | Permiso | Descripción |
| --- | --- | --- | --- |
| `POST` | `/api/v1/chatbot/chat` | Opcional (JWT) | Consulta conversacional con telemetría PostgreSQL y ML en tiempo real |
| `POST` | `/api/v1/chatbot/chat-multimodal` | Opcional (JWT) | Diagnóstico técnico con imagen adjunta (`JPEG`, `PNG`, `WebP`) |
| `POST` | `/api/v1/chatbot/crear-orden-trabajo` | Opcional (JWT) | Crea una Orden de Trabajo real con 1 clic desde el asistente |
| `POST` | `/api/v1/chatbot/crear-plan` | Opcional (JWT) | Crea un Plan de Mantenimiento real con 1 clic desde el asistente |
| `GET` / `POST` | `/api/v1/chatbot/history/{id}`, `/clear`, `/quick-questions` | Público | Historial de sesión, limpieza de contexto y preguntas rápidas |
| `POST` / `GET` | `/api/v1/notificaciones/`, `/me`, `/{id}/leer`, `DELETE /{id}` | Autenticado / RBAC | Gestión de notificaciones persistentes y envío Expo Push |
| `WS` | `/api/v1/notificaciones/ws` | WebSocket | Canal instantáneo de alertas operativas y eventos IA |
| `GET` | `/api/v1/dashboard/resumen` | Autenticado | KPIs ejecutivos: estados de activos, MTBF, MTTR, disponibilidad inherente, costos MRO, órdenes y actividad reciente |

---

## Consideraciones para Producción

- **Orígenes CORS:** Configurar `allow_origins` en [`main.py`](./main.py) con los dominios autorizados del frontend web antes de exponer a internet.
- **Validación Criptográfica JWT:** En despliegues sin API Gateway intermedio, activar la verificación de firma con `SUPABASE_JWT_SECRET` / JWKS en [`core/security.py`](./core/security.py) y deshabilitar tokens `demo-` en [`api/v1/endpoints/twin_ws.py`](./api/v1/endpoints/twin_ws.py).
- **Pool Asíncrono PostgreSQL:** [`db/session.py`](./db/session.py) mantiene un pool persistente (`pool_size=10`, `max_overflow=20`, `pool_recycle=1800`, `pool_pre_ping=True`) optimizado para Supabase.
